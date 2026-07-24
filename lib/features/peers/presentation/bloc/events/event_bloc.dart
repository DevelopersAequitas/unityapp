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
    // Only show full-screen loading indicator if not loaded yet
    if (state is! EventLoaded) {
      emit(EventLoading());
    }

    try {
      final result = await _eventService.fetchEvents();
      if (result['success'] == true) {
        List<EventModel> events = result['events'] as List<EventModel>;

        // 1. Fetch user's confirmed/paid registrations
        List<dynamic> myRegItems = [];
        try {
          final myRegResult = await _eventService.fetchMyRegistrations();
          if (myRegResult['success'] == true && myRegResult['data'] != null) {
            final data = myRegResult['data'] as Map<String, dynamic>;
            myRegItems = data['items'] as List<dynamic>? ?? [];
          }
        } catch (e) {
          debugPrint('Error fetching my registrations: $e');
        }

        // 2. Fetch my registration requests
        List<dynamic> requestItems = [];
        try {
          final requestsResult = await _eventService.fetchMyRegistrationRequests();
          if (requestsResult['success'] == true && requestsResult['data'] != null) {
            final data = requestsResult['data'] as Map<String, dynamic>;
            requestItems = data['items'] as List<dynamic>? ?? [];
          }
        } catch (e) {
          debugPrint('Error fetching my registration requests: $e');
        }

        // Merge confirmed registrations & request status into events
        if (myRegItems.isNotEmpty || requestItems.isNotEmpty) {
          events = events.map((e) {
            // Check myRegItems first (takes highest precedence for confirmed payment/registration)
            final regMatch = myRegItems.firstWhere(
              (req) =>
                  req is Map<String, dynamic> &&
                  (req['occurrence_id']?.toString() == e.occurrenceId ||
                      req['event_id']?.toString() == e.eventId),
              orElse: () => null,
            );

            if (regMatch != null && regMatch is Map<String, dynamic>) {
              final parsedReg = UserRegistrationInfo.fromJson(regMatch);
              final st = parsedReg.status?.toLowerCase() ?? '';
              final pst = parsedReg.paymentStatus?.toLowerCase() ?? '';
              final isConfirmed = parsedReg.isRegistered ||
                  st == 'registered' ||
                  st == 'confirmed' ||
                  st == 'completed' ||
                  pst == 'paid' ||
                  pst == 'completed' ||
                  pst == 'success';

              return e.copyWith(
                userRegistration: UserRegistrationInfo(
                  isRegistered: isConfirmed,
                  registrationId:
                      parsedReg.registrationId ?? e.userRegistration?.registrationId,
                  status: isConfirmed ? (parsedReg.status ?? 'registered') : parsedReg.status,
                  paymentStatus:
                      isConfirmed ? (parsedReg.paymentStatus ?? 'paid') : parsedReg.paymentStatus,
                  checkoutUrl: parsedReg.checkoutUrl ?? e.userRegistration?.checkoutUrl,
                  qrCodeUrl: parsedReg.qrCodeUrl ?? e.userRegistration?.qrCodeUrl,
                ),
              );
            }

            // Check requestItems second
            final reqMatch = requestItems.firstWhere(
              (req) =>
                  req is Map<String, dynamic> &&
                  (req['occurrence_id']?.toString() == e.occurrenceId ||
                      req['event_id']?.toString() == e.eventId),
              orElse: () => null,
            );

            if (reqMatch != null && reqMatch is Map<String, dynamic>) {
              final status = reqMatch['status']?.toString();
              final paymentStatus = reqMatch['payment_status']?.toString();
              final registrationId = reqMatch['registration_id']?.toString();
              final checkoutUrl =
                  reqMatch['checkout_url']?.toString() ??
                  reqMatch['payment_url']?.toString();
              final qrCodeUrl = reqMatch['qr_code_url']?.toString();

              final stLower = status?.toLowerCase() ?? '';
              final pstLower = paymentStatus?.toLowerCase() ?? '';
              final isConfirmed = stLower == 'registered' ||
                  stLower == 'confirmed' ||
                  stLower == 'completed' ||
                  pstLower == 'paid' ||
                  pstLower == 'completed' ||
                  pstLower == 'success';

              if (e.userRegistration == null) {
                return e.copyWith(
                  userRegistration: UserRegistrationInfo(
                    isRegistered: isConfirmed,
                    registrationId: registrationId,
                    status: status ?? (isConfirmed ? 'registered' : 'pending'),
                    paymentStatus:
                        paymentStatus ?? (isConfirmed ? 'paid' : 'pending'),
                    checkoutUrl: checkoutUrl,
                    qrCodeUrl: qrCodeUrl,
                  ),
                );
              } else {
                return e.copyWith(
                  userRegistration: UserRegistrationInfo(
                    isRegistered:
                        isConfirmed || e.userRegistration!.isRegistered,
                    registrationId:
                        e.userRegistration!.registrationId ?? registrationId,
                    status: isConfirmed
                        ? 'registered'
                        : (status ?? e.userRegistration!.status),
                    paymentStatus: isConfirmed
                        ? 'paid'
                        : (paymentStatus ?? e.userRegistration!.paymentStatus),
                    checkoutUrl:
                        checkoutUrl ?? e.userRegistration!.checkoutUrl,
                    qrCodeUrl:
                        qrCodeUrl ?? e.userRegistration!.qrCodeUrl,
                  ),
                );
              }
            }

            return e;
          }).toList();
        }

        // 3. For any events with a registrationId that are still pending, verify latest payment status directly
        List<EventModel> updatedEvents = [];
        for (var e in events) {
          final regId = e.userRegistration?.registrationId;
          if (regId != null && regId.isNotEmpty) {
            final st = e.userRegistration?.status?.toLowerCase() ?? '';
            final pst = e.userRegistration?.paymentStatus?.toLowerCase() ?? '';
            if (st != 'registered' && pst != 'paid') {
              try {
                final statusResult = await _eventService.checkPaymentStatus(regId);
                if (statusResult['success'] == true && statusResult['data'] != null) {
                  final data = statusResult['data'] as Map<String, dynamic>;
                  final parsedReg = UserRegistrationInfo.fromJson(data);
                  if (parsedReg.isRegistered ||
                      parsedReg.status?.toLowerCase() == 'registered' ||
                      parsedReg.paymentStatus?.toLowerCase() == 'paid') {
                    e = e.copyWith(
                      userRegistration: UserRegistrationInfo(
                        isRegistered: true,
                        registrationId: regId,
                        status: parsedReg.status ?? 'registered',
                        paymentStatus: parsedReg.paymentStatus ?? 'paid',
                        checkoutUrl: parsedReg.checkoutUrl ?? e.userRegistration?.checkoutUrl,
                        qrCodeUrl: parsedReg.qrCodeUrl ?? e.userRegistration?.qrCodeUrl,
                        qrCodeSvg: parsedReg.qrCodeSvg ?? e.userRegistration?.qrCodeSvg,
                        qrToken: parsedReg.qrToken ?? e.userRegistration?.qrToken,
                      ),
                    );
                  }
                }
              } catch (err) {
                debugPrint('Error checking individual payment status for $regId: $err');
              }
            }
          }
          updatedEvents.add(e);
        }
        events = updatedEvents;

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
              registrationData['payment_url']?.toString() ??
              registrationData['visitor_registration_form_url']?.toString() ??
              registrationData['form_url']?.toString();
        }

        // Fetch fresh myRegistrations & myRegistrationRequests to guarantee immediate accurate status
        List<dynamic> myRegItems = [];
        List<dynamic> requestItems = [];
        try {
          final regRes = await _eventService.fetchMyRegistrations();
          if (regRes['success'] == true && regRes['data'] != null) {
            myRegItems = (regRes['data'] as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
          }
        } catch (_) {}

        try {
          final reqRes = await _eventService.fetchMyRegistrationRequests();
          if (reqRes['success'] == true && reqRes['data'] != null) {
            requestItems = (reqRes['data'] as Map<String, dynamic>)['items'] as List<dynamic>? ?? [];
          }
        } catch (_) {}

        // Update the target event registration status directly
        final updatedEvents = currentState.events.map((e) {
          if (e.occurrenceId == event.occurrenceId || e.eventId == resolvedEventId) {
            UserRegistrationInfo? newUserReg;

            if (registrationData != null &&
                registrationData is Map<String, dynamic>) {
              newUserReg = UserRegistrationInfo.fromJson(registrationData);
            }

            // Check myRegItems first
            final regMatch = myRegItems.firstWhere(
              (r) =>
                  r is Map<String, dynamic> &&
                  (r['occurrence_id']?.toString() == e.occurrenceId ||
                      r['event_id']?.toString() == e.eventId),
              orElse: () => null,
            );
            if (regMatch != null && regMatch is Map<String, dynamic>) {
              newUserReg = UserRegistrationInfo.fromJson(regMatch);
            }

            // Check requestItems second
            final reqMatch = requestItems.firstWhere(
              (r) =>
                  r is Map<String, dynamic> &&
                  (r['occurrence_id']?.toString() == e.occurrenceId ||
                      r['event_id']?.toString() == e.eventId),
              orElse: () => null,
            );
            if (reqMatch != null && reqMatch is Map<String, dynamic>) {
              final reqReg = UserRegistrationInfo.fromJson(reqMatch);
              newUserReg = UserRegistrationInfo(
                isRegistered: reqReg.isRegistered || (newUserReg?.isRegistered ?? false),
                registrationId: reqReg.registrationId ?? newUserReg?.registrationId,
                status: reqReg.status ?? newUserReg?.status ?? (event.isCrossCircle ? 'requested' : 'registered'),
                paymentStatus: reqReg.paymentStatus ?? newUserReg?.paymentStatus ?? (e.isPaid ? 'pending' : 'completed'),
                checkoutUrl: reqReg.checkoutUrl ?? newUserReg?.checkoutUrl ?? checkoutUrl,
                qrCodeUrl: reqReg.qrCodeUrl ?? newUserReg?.qrCodeUrl,
              );
            }

            if (newUserReg == null || (newUserReg.status == null && newUserReg.paymentStatus == null)) {
              newUserReg = UserRegistrationInfo(
                isRegistered: event.isCrossCircle ? false : true,
                status: event.isCrossCircle ? 'requested' : 'registered',
                paymentStatus: e.isPaid ? 'pending' : 'completed',
                checkoutUrl: checkoutUrl,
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
