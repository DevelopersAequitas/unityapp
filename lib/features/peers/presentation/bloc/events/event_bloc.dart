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
        final List<EventModel> events = result['events'] as List<EventModel>;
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
      final Map<String, dynamic> result;
      if (event.eventId != null) {
        result = await _eventService.registerAsVisitorUser(event.eventId!, event.occurrenceId);
      } else {
        result = await _eventService.registerForEvent(event.occurrenceId);
      }

      if (result['success'] == true) {
        final registrationData = result['data']?['user_registration'] ?? result['data'];
        String? checkoutUrl;
        if (registrationData != null && registrationData is Map<String, dynamic>) {
          checkoutUrl = registrationData['checkout_url']?.toString() ?? registrationData['payment_url']?.toString();
        }

        // Optimistically update the registration status of the target event in our list
        final updatedEvents = currentState.events.map((e) {
          if (e.occurrenceId == event.occurrenceId) {
            UserRegistrationInfo? newUserReg;
            
            if (registrationData != null && registrationData is Map<String, dynamic>) {
              newUserReg = UserRegistrationInfo.fromJson(registrationData);
            } else {
              newUserReg = UserRegistrationInfo(
                isRegistered: true,
                status: 'registered',
                paymentStatus: e.isPaid ? 'pending' : 'completed',
              );
            }

            return e.copyWith(
              userRegistration: newUserReg,
              registeredCount: e.registeredCount + 1,
              availableSeats: e.availableSeats != null && e.availableSeats! > 0 
                  ? e.availableSeats! - 1 
                  : e.availableSeats,
            );
          }
          return e;
        }).toList();

        emit(currentState.copyWith(
          events: updatedEvents,
          isRegistering: false,
          registrationSuccessMessage: result['message'] ?? 'Successfully registered for event!',
          checkoutUrl: checkoutUrl,
        ));
      } else {
        emit(currentState.copyWith(
          isRegistering: false,
          registrationErrorMessage: result['message'] ?? 'Failed to register for event.',
        ));
      }
    } catch (e) {
      emit(currentState.copyWith(
        isRegistering: false,
        registrationErrorMessage: 'An error occurred during registration: $e',
      ));
    }
  }
}
