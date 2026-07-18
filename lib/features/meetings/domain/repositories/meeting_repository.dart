import '../entities/meeting.dart';

abstract class MeetingRepository {
  Future<List<Meeting>> getSentMeetings({int page = 1});
  Future<List<Meeting>> getPendingMeetings({int page = 1, String? status});
  Future<List<Meeting>> getMeetingHistory();
  Future<void> acceptMeeting(String id);
  Future<void> rejectMeeting(String id);
  Future<void> rescheduleMeeting(
    String id,
    DateTime newScheduledAt,
    String newPlace,
    String reason,
  );
  Future<void> approveReschedule(String rescheduleRequestId);
  Future<void> rejectReschedule(String rescheduleRequestId);
  Future<void> createMeeting({
    required String requesteeId,
    required DateTime scheduledAt,
    required String place,
    required String message,
  });
}
