import '../../domain/entities/meeting.dart';
import '../../domain/repositories/meeting_repository.dart';
import '../datasources/meeting_remote_data_source.dart';

class MeetingRepositoryImpl implements MeetingRepository {
  final MeetingRemoteDataSource remoteDataSource;

  MeetingRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<Meeting>> getSentMeetings({int page = 1}) {
    return remoteDataSource.getSentMeetings(page: page);
  }

  @override
  Future<List<Meeting>> getPendingMeetings({int page = 1, String? status = 'pending'}) {
    return remoteDataSource.getPendingMeetings(page: page, status: status);
  }

  @override
  Future<List<Meeting>> getMeetingHistory() async {
    try {
      final sent = await remoteDataSource.getSentMeetings(page: 1);
      final received = await remoteDataSource.getPendingMeetings(page: 1, status: null);
      
      final history = <Meeting>[];
      history.addAll(sent.where((m) => m.status == 'rejected'));
      history.addAll(received.where((m) => m.status == 'rejected'));
      history.addAll(sent.where((m) => m.status == 'accepted' || m.status == 'scheduled'));
      history.addAll(received.where((m) => m.status == 'accepted' || m.status == 'scheduled'));
      
      history.sort((a, b) => b.scheduledAt.compareTo(a.scheduledAt));
      return history;
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<void> acceptMeeting(String id) {
    return remoteDataSource.acceptMeeting(id);
  }

  @override
  Future<void> rejectMeeting(String id) {
    return remoteDataSource.rejectMeeting(id);
  }

  @override
  Future<void> rescheduleMeeting(
    String id,
    DateTime newScheduledAt,
    String newPlace,
    String reason,
  ) {
    return remoteDataSource.rescheduleMeeting(
      id,
      newScheduledAt.toUtc().toIso8601String(),
      newPlace,
      reason,
    );
  }

  @override
  Future<void> approveReschedule(String rescheduleRequestId) {
    return remoteDataSource.approveReschedule(rescheduleRequestId);
  }

  @override
  Future<void> rejectReschedule(String rescheduleRequestId) {
    return remoteDataSource.rejectReschedule(rescheduleRequestId);
  }

  @override
  Future<void> createMeeting({
    required String requesteeId,
    required DateTime scheduledAt,
    required String place,
    required String message,
  }) {
    return remoteDataSource.createMeeting(
      requesteeId: requesteeId,
      scheduledAt: scheduledAt.toUtc().toIso8601String(),
      place: place,
      message: message,
    );
  }
}
