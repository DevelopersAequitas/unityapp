import 'package:equatable/equatable.dart';
import 'package:unity/models/event_model.dart';

abstract class EventBlocState extends Equatable {
  const EventBlocState();

  @override
  List<Object?> get props => [];
}

class EventInitial extends EventBlocState {}

class EventLoading extends EventBlocState {}

class EventLoaded extends EventBlocState {
  final List<EventModel> events;
  final bool isRegistering;
  final String? registrationSuccessMessage;
  final String? registrationErrorMessage;
  final String? checkoutUrl;
  final String? error;

  const EventLoaded({
    required this.events,
    this.isRegistering = false,
    this.registrationSuccessMessage,
    this.registrationErrorMessage,
    this.checkoutUrl,
    this.error,
  });

  EventLoaded copyWith({
    List<EventModel>? events,
    bool? isRegistering,
    String? registrationSuccessMessage,
    String? registrationErrorMessage,
    String? checkoutUrl,
    String? error,
  }) {
    return EventLoaded(
      events: events ?? this.events,
      isRegistering: isRegistering ?? this.isRegistering,
      registrationSuccessMessage: registrationSuccessMessage,
      registrationErrorMessage: registrationErrorMessage,
      checkoutUrl: checkoutUrl,
      error: error ?? this.error,
    );
  }

  @override
  List<Object?> get props => [
        events,
        isRegistering,
        registrationSuccessMessage,
        registrationErrorMessage,
        checkoutUrl,
        error,
      ];
}

class EventError extends EventBlocState {
  final String message;

  const EventError(this.message);

  @override
  List<Object?> get props => [message];
}
