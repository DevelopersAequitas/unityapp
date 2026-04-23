import 'package:equatable/equatable.dart';

abstract class MeetingEvent extends Equatable {
  const MeetingEvent();

  @override
  List<Object?> get props => [];
}

class FetchSentMeetingsEvent extends MeetingEvent {
  final int page;
  const FetchSentMeetingsEvent({this.page = 1});
  @override
  List<Object?> get props => [page];
}

class FetchPendingMeetingsEvent extends MeetingEvent {
  final int page;
  const FetchPendingMeetingsEvent({this.page = 1});
  @override
  List<Object?> get props => [page];
}

class FetchMeetingHistoryEvent extends MeetingEvent {}

class AcceptMeetingEvent extends MeetingEvent {
  final String id;
  const AcceptMeetingEvent(this.id);
  @override
  List<Object?> get props => [id];
}

class RejectMeetingEvent extends MeetingEvent {
  final String id;
  const RejectMeetingEvent(this.id);
  @override
  List<Object?> get props => [id];
}

class CreateMeetingRequestEvent extends MeetingEvent {
  final String requesteeId;
  final DateTime scheduledAt;
  final String place;
  final String message;

  const CreateMeetingRequestEvent({
    required this.requesteeId,
    required this.scheduledAt,
    required this.place,
    required this.message,
  });

  @override
  List<Object?> get props => [requesteeId, scheduledAt, place, message];
}
