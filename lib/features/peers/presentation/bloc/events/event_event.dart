import 'package:equatable/equatable.dart';

abstract class EventBlocEvent extends Equatable {
  const EventBlocEvent();

  @override
  List<Object?> get props => [];
}

class FetchEventsEvent extends EventBlocEvent {
  final bool forceRefresh;

  const FetchEventsEvent({this.forceRefresh = false});

  @override
  List<Object?> get props => [forceRefresh];
}

class RegisterForEventEvent extends EventBlocEvent {
  final String occurrenceId;
  final String? eventId;
  final bool isCrossCircle;
  final String? requestReason;

  const RegisterForEventEvent({
    required this.occurrenceId,
    this.eventId,
    this.isCrossCircle = false,
    this.requestReason,
  });

  @override
  List<Object?> get props => [
    occurrenceId,
    eventId,
    isCrossCircle,
    requestReason,
  ];
}
