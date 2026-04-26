import '../repositories/meeting_repository.dart';

class RejectMeetingUseCase {
  final MeetingRepository repository;

  RejectMeetingUseCase(this.repository);

  Future<void> execute(String id) {
    return repository.rejectMeeting(id);
  }
}
