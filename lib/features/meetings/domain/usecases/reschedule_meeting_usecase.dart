import '../repositories/meeting_repository.dart';

class RescheduleMeetingUseCase {
  final MeetingRepository repository;

  RescheduleMeetingUseCase(this.repository);

  Future<void> execute(
    String id,
    DateTime newScheduledAt,
    String newPlace,
    String reason,
  ) {
    return repository.rescheduleMeeting(id, newScheduledAt, newPlace, reason);
  }
}
