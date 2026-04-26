import '../../domain/entities/meeting.dart';

class MeetingAttendeeModel extends MeetingAttendee {
  const MeetingAttendeeModel({
    required super.id,
    required super.name,
    super.profilePhotoUrl,
    super.companyName,
    super.designation,
  });

  factory MeetingAttendeeModel.fromJson(Map<String, dynamic> json) {
    return MeetingAttendeeModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? json['full_name']?.toString() ?? 'Unknown',
      profilePhotoUrl: json['profile_photo_url']?.toString(),
      companyName: json['company_name']?.toString(),
      designation: json['designation']?.toString(),
    );
  }
}

class MeetingModel extends Meeting {
  const MeetingModel({
    required super.id,
    required super.requesterId,
    required super.inviteeId,
    required super.message,
    required super.place,
    required super.scheduledAt,
    required super.status,
    required super.createdAt,
    super.respondedAt,
    required super.requester,
    required super.invitee,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    final requester = MeetingAttendeeModel.fromJson(json['requester'] is Map<String, dynamic> ? json['requester'] : {});
    final invitee = MeetingAttendeeModel.fromJson(json['invitee'] is Map<String, dynamic> ? json['invitee'] : {});
    
    return MeetingModel(
      id: json['id']?.toString() ?? '',
      requesterId: json['requester_id']?.toString() ?? '',
      inviteeId: json['invitee_id']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      place: json['place']?.toString() ?? '',
      scheduledAt: json['scheduled_at'] != null ? DateTime.parse(json['scheduled_at']) : DateTime.now(),
      status: json['status']?.toString() ?? 'pending',
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : DateTime.now(),
      respondedAt: json['responded_at'] != null ? DateTime.parse(json['responded_at']) : null,
      requester: requester,
      invitee: invitee,
    );
  }
}
