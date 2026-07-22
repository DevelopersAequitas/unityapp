import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_event.dart';
import 'package:unity/features/peers/presentation/bloc/events/event_state.dart';
import 'package:unity/services/event_service.dart';
import 'package:unity/models/event_model.dart';

class EventBloc extends Bloc<EventBlocEvent, EventBlocState> {
  final EventService _eventService;

  EventBloc({EventService? eventService})
    : _eventService = eventService ?? EventService(),
      super(EventInitial()) {
    on<FetchEventsEvent>(_onFetchEvents);
    on<RegisterForEventEvent>(_onRegisterForEvent);
  }

  Future<void> _onFetchEvents(
    FetchEventsEvent event,
    Emitter<EventBlocState> emit,
  ) async {
    // If not loaded yet, or it is a forced refresh, show the loading indicator
    if (state is! EventLoaded || event.forceRefresh) {
      emit(EventLoading());
    }

    try {
      final result = await _eventService.fetchEvents();
      if (result['success'] == true) {
        List<EventModel> events = result['events'] as List<EventModel>;

        // Fetch my registration requests
        List<dynamic> requestItems = [];
        try {
          final requestsResult = await _eventService
              .fetchMyRegistrationRequests();
          if (requestsResult['success'] == true &&
              requestsResult['data'] != null) {
            final data = requestsResult['data'] as Map<String, dynamic>;
            requestItems = data['items'] as List<dynamic>? ?? [];
          }
        } catch (e) {
          debugPrint('Error fetching my registration requests: $e');
        }

        // Merge request status into events
        if (requestItems.isNotEmpty) {
          events = events.map((e) {
            final match = requestItems.firstWhere(
              (req) =>
                  req is Map<String, dynamic> &&
                  (req['occurrence_id']?.toString() == e.occurrenceId ||
                      req['event_id']?.toString() == e.eventId),
              orElse: () => null,
            );

            if (match != null && match is Map<String, dynamic>) {
              final status = match['status']?.toString();
              final registrationId = match['registration_id']?.toString();

              if (e.userRegistration == null ||
                  e.userRegistration!.status == null ||
                  e.userRegistration!.status!.isEmpty) {
                return e.copyWith(
                  userRegistration: UserRegistrationInfo(
                    isRegistered: false,
                    registrationId: registrationId,
                    status: status,
                    paymentStatus: 'pending',
                  ),
                );
              } else {
                return e.copyWith(
                  userRegistration: UserRegistrationInfo(
                    isRegistered: e.userRegistration!.isRegistered,
                    registrationId:
                        e.userRegistration!.registrationId ?? registrationId,
                    status: status ?? e.userRegistration!.status,
                    paymentStatus: e.userRegistration!.paymentStatus,
                    checkoutUrl: e.userRegistration!.checkoutUrl,
                    qrCodeUrl: e.userRegistration!.qrCodeUrl,
                  ),
                );
              }
            }
            return e;
          }).toList();
        }

        emit(EventLoaded(events: events));
      } else {
        emit(EventError(result['message'] ?? 'Failed to fetch events'));
      }
    } catch (e) {
      emit(EventError('An error occurred while fetching events: $e'));
    }
  }

  Future<void> _onRegisterForEvent(
    RegisterForEventEvent event,
    Emitter<EventBlocState> emit,
  ) async {
    if (state is! EventLoaded) return;
    final currentState = state as EventLoaded;

    emit(currentState.copyWith(isRegistering: true));

    try {
      // Dynamically resolve eventId if it is null or empty
      String? resolvedEventId = event.eventId;
      if (resolvedEventId == null || resolvedEventId.isEmpty) {
        try {
          final target = currentState.events.firstWhere(
            (e) => e.occurrenceId == event.occurrenceId,
          );
          resolvedEventId = target.eventId;
        } catch (_) {
          // Fallback if not found in current list
        }
      }

      if (resolvedEventId == null || resolvedEventId.isEmpty) {
        emit(
          currentState.copyWith(
            isRegistering: false,
            registrationErrorMessage:
                'Could not resolve Event ID for registration.',
          ),
        );
        return;
      }

      final Map<String, dynamic> result;
      if (event.isVisitor && event.visitorData != null) {
        result = await _eventService.registerPublicVisitorForEvent(
          eventId: resolvedEventId,
          occurrenceId: event.occurrenceId,
          visitorData: event.visitorData!,
        );
      } else if (event.isCrossCircle) {
        result = await _eventService.requestRegistrationForEvent(
          resolvedEventId,
          event.occurrenceId,
          requestReason: event.requestReason,
        );
      } else {
        result = await _eventService.registerForEvent(
          resolvedEventId,
          event.occurrenceId,
        );
      }

      if (result['success'] == true) {
        final registrationData =
            result['data']?['user_registration'] ?? result['data'];
        String? checkoutUrl;
        if (registrationData != null &&
            registrationData is Map<String, dynamic>) {
          checkoutUrl =
              registrationData['checkout_url']?.toString() ??
              registrationData['payment_url']?.toString();
        }

        // Optimistically update the registration status of the target event in our list
        final updatedEvents = currentState.events.map((e) {
          if (e.occurrenceId == event.occurrenceId) {
            UserRegistrationInfo? newUserReg;

            if (registrationData != null &&
                registrationData is Map<String, dynamic>) {
              newUserReg = UserRegistrationInfo.fromJson(registrationData);
            } else {
              newUserReg = UserRegistrationInfo(
                isRegistered: event.isCrossCircle ? false : true,
                status: event.isCrossCircle ? 'pending' : 'registered',
                paymentStatus: e.isPaid ? 'pending' : 'completed',
              );
            }

            return e.copyWith(
              userRegistration: newUserReg,
              registeredCount: event.isCrossCircle
                  ? e.registeredCount
                  : e.registeredCount + 1,
              availableSeats:
                  !event.isCrossCircle &&
                      e.availableSeats != null &&
                      e.availableSeats! > 0
                  ? e.availableSeats! - 1
                  : e.availableSeats,
            );
          }
          return e;
        }).toList();

        emit(
          currentState.copyWith(
            events: updatedEvents,
            isRegistering: false,
            registrationSuccessMessage:
                result['message'] ??
                (event.isCrossCircle
                    ? 'Registration request submitted successfully!'
                    : 'Successfully registered for event!'),
            checkoutUrl: checkoutUrl,
            registrationData: registrationData is Map<String, dynamic>
                ? registrationData
                : null,
          ),
        );
      } else {
        emit(
          currentState.copyWith(
            isRegistering: false,
            registrationErrorMessage:
                result['message'] ?? 'Failed to register for event.',
          ),
        );
      }
    } catch (e) {
      emit(
        currentState.copyWith(
          isRegistering: false,
          registrationErrorMessage: 'An error occurred during registration: $e',
        ),
      );
    }
  }
}
