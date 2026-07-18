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

/// Removes a meeting from the local state immediately after it has been logged
/// as a completed meeting — no need to re-fetch from the API.
class RemoveMeetingFromListEvent extends MeetingEvent {
  final String meetingId;
  const RemoveMeetingFromListEvent(this.meetingId);

  @override
  List<Object?> get props => [meetingId];
}

/// User B proposes a new time for an accepted meeting.
class RescheduleMeetingEvent extends MeetingEvent {
  final String meetingId;
  final DateTime newScheduledAt;
  final String newPlace;
  final String reason;

  const RescheduleMeetingEvent({
    required this.meetingId,
    required this.newScheduledAt,
    required this.newPlace,
    required this.reason,
  });

  @override
  List<Object?> get props => [meetingId, newScheduledAt, newPlace, reason];
}

class ApproveMeetingRescheduleEvent extends MeetingEvent {
  final String rescheduleRequestId;

  const ApproveMeetingRescheduleEvent(this.rescheduleRequestId);

  @override
  List<Object?> get props => [rescheduleRequestId];
}

class RejectMeetingRescheduleEvent extends MeetingEvent {
  final String rescheduleRequestId;

  const RejectMeetingRescheduleEvent(this.rescheduleRequestId);

  @override
  List<Object?> get props => [rescheduleRequestId];
}

