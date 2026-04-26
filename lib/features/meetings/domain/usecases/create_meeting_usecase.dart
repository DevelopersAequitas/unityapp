import '../repositories/meeting_repository.dart';

class CreateMeetingUseCase {
  final MeetingRepository repository;

  CreateMeetingUseCase(this.repository);

  Future<void> execute({
    required String requesteeId,
    required DateTime scheduledAt,
    required String place,
    required String message,
  }) {
    return repository.createMeeting(
      requesteeId: requesteeId,
      scheduledAt: scheduledAt,
      place: place,
      message: message,
    );
  }
}
