import 'package:equatable/equatable.dart';

class MeetingAttendee extends Equatable {
  final String id;
  final String name;
  final String? profilePhotoUrl;
  final String? companyName;
  final String? designation;

  const MeetingAttendee({
    required this.id,
    required this.name,
    this.profilePhotoUrl,
    this.companyName,
    this.designation,
  });

  @override
  List<Object?> get props => [id, name, profilePhotoUrl, companyName, designation];
}

class MeetingRescheduleRequest extends Equatable {
  final String id;
  final String meetingRequestId;
  final DateTime oldScheduledAt;
  final DateTime newScheduledAt;
  final String oldPlace;
  final String newPlace;
  final String reason;
  final String status;
  final String requestedByUserId;
  final String requestedToUserId;

  const MeetingRescheduleRequest({
    required this.id,
    required this.meetingRequestId,
    required this.oldScheduledAt,
    required this.newScheduledAt,
    required this.oldPlace,
    required this.newPlace,
    required this.reason,
    required this.status,
    required this.requestedByUserId,
    required this.requestedToUserId,
  });

  @override
  List<Object?> get props => [
        id,
        meetingRequestId,
        oldScheduledAt,
        newScheduledAt,
        oldPlace,
        newPlace,
        reason,
        status,
        requestedByUserId,
        requestedToUserId,
      ];
}

class Meeting extends Equatable {
  final String id;
  final String requesterId;
  final String inviteeId;
  final String message;
  final String place;
  final DateTime scheduledAt;
  final String status;
  final DateTime createdAt;
  final DateTime? respondedAt;
  final MeetingAttendee requester;
  final MeetingAttendee invitee;
  final MeetingRescheduleRequest? rescheduleRequest;

  const Meeting({
    required this.id,
    required this.requesterId,
    required this.inviteeId,
    required this.message,
    required this.place,
    required this.scheduledAt,
    required this.status,
    required this.createdAt,
    this.respondedAt,
    required this.requester,
    required this.invitee,
    this.rescheduleRequest,
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted' || status == 'scheduled';
  bool get isRejected => status == 'rejected';

  @override
  List<Object?> get props => [
    id, requesterId, inviteeId, message, place, scheduledAt, status, createdAt, respondedAt, requester, invitee, rescheduleRequest,
  ];
}

