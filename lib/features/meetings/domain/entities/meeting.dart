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
  });

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';
  bool get isRejected => status == 'rejected';

  @override
  List<Object?> get props => [
    id, requesterId, inviteeId, message, place, scheduledAt, status, createdAt, respondedAt, requester, invitee,
  ];
}
