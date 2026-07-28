import '../../../../utils/date_time_utils.dart';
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

class MeetingRescheduleRequestModel extends MeetingRescheduleRequest {
  const MeetingRescheduleRequestModel({
    required super.id,
    required super.meetingRequestId,
    required super.oldScheduledAt,
    required super.newScheduledAt,
    required super.oldPlace,
    required super.newPlace,
    required super.reason,
    required super.status,
    required super.requestedByUserId,
    required super.requestedToUserId,
  });

  factory MeetingRescheduleRequestModel.fromJson(Map<String, dynamic> json) {
    return MeetingRescheduleRequestModel(
      id: json['reschedule_request_id']?.toString() ?? json['id']?.toString() ?? '',
      meetingRequestId: json['p2p_meeting_request_id']?.toString() ?? json['meeting_request_id']?.toString() ?? '',
      oldScheduledAt: DateTimeUtils.parseToUtc(json['old_scheduled_at']?.toString()).toLocal(),
      newScheduledAt: DateTimeUtils.parseToUtc(json['new_scheduled_at']?.toString()).toLocal(),
      oldPlace: json['old_place']?.toString() ?? '',
      newPlace: json['new_place']?.toString() ?? '',
      reason: json['reason']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      requestedByUserId: json['requested_by_user_id']?.toString() ?? '',
      requestedToUserId: json['requested_to_user_id']?.toString() ?? '',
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
    super.rescheduleRequest,
  });

  factory MeetingModel.fromJson(Map<String, dynamic> json) {
    final requester = MeetingAttendeeModel.fromJson(json['requester'] is Map<String, dynamic> ? json['requester'] : {});
    final invitee = MeetingAttendeeModel.fromJson(json['invitee'] is Map<String, dynamic> ? json['invitee'] : {});
    
    MeetingRescheduleRequest? rescheduleRequest;
    if (json['reschedule_request'] is Map<String, dynamic>) {
      rescheduleRequest = MeetingRescheduleRequestModel.fromJson(json['reschedule_request']);
    } else if (json['reschedule_requests'] is List && (json['reschedule_requests'] as List).isNotEmpty) {
      final list = json['reschedule_requests'] as List;
      final pendingReq = list.firstWhere(
        (item) => item is Map<String, dynamic> && item['status'] == 'pending',
        orElse: () => list.first,
      );
      if (pendingReq is Map<String, dynamic>) {
        rescheduleRequest = MeetingRescheduleRequestModel.fromJson(pendingReq);
      }
    }
    
    return MeetingModel(
      id: json['id']?.toString() ?? '',
      requesterId: json['requester_id']?.toString() ?? '',
      inviteeId: json['invitee_id']?.toString() ?? '',
      message: json['message']?.toString() ?? '',
      place: json['place']?.toString() ?? '',
      scheduledAt: DateTimeUtils.parseToUtc(json['scheduled_at']?.toString()).toLocal(),
      status: json['status']?.toString() ?? 'pending',
      createdAt: DateTimeUtils.parseToUtc(json['created_at']?.toString()).toLocal(),
      respondedAt: json['responded_at'] != null ? DateTimeUtils.parseToUtc(json['responded_at']?.toString()).toLocal() : null,
      requester: requester,
      invitee: invitee,
      rescheduleRequest: rescheduleRequest,
    );
  }
}
