import '../repositories/meeting_repository.dart';

class ApproveRescheduleUseCase {
  final MeetingRepository repository;

  ApproveRescheduleUseCase(this.repository);

  Future<void> execute(String rescheduleRequestId) {
    return repository.approveReschedule(rescheduleRequestId);
  }
}
