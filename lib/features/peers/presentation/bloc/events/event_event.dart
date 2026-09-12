import 'package:equatable/equatable.dart';

abstract class EventBlocEvent extends Equatable {
  const EventBlocEvent();

  @override
  List<Object?> get props => [];
}

class FetchEventsEvent extends EventBlocEvent {
  final bool forceRefresh;
  final String? circleId;

  const FetchEventsEvent({this.forceRefresh = false, this.circleId});

  @override
  List<Object?> get props => [forceRefresh, circleId];
}

class RegisterForEventEvent extends EventBlocEvent {
  final String occurrenceId;
  final String? eventId;
  final bool isCrossCircle;
  final String? requestReason;
  final String? couponCode;
  final bool isVisitor;
  final Map<String, dynamic>? visitorData;

  const RegisterForEventEvent({
    required this.occurrenceId,
    this.eventId,
    this.isCrossCircle = false,
    this.requestReason,
    this.couponCode,
    this.isVisitor = false,
    this.visitorData,
  });

  @override
  List<Object?> get props => [
    occurrenceId,
    eventId,
    isCrossCircle,
    requestReason,
    couponCode,
    isVisitor,
    visitorData,
  ];
}

class VerifyEventPaymentStatusEvent extends EventBlocEvent {
  final String registrationId;
  final String? occurrenceId;

  const VerifyEventPaymentStatusEvent({
    required this.registrationId,
    this.occurrenceId,
  });

  @override
  List<Object?> get props => [registrationId, occurrenceId];
}
