import '../repositories/meeting_repository.dart';

class RejectRescheduleUseCase {
  final MeetingRepository repository;

  RejectRescheduleUseCase(this.repository);

  Future<void> execute(String rescheduleRequestId) {
    return repository.rejectReschedule(rescheduleRequestId);
  }
}
