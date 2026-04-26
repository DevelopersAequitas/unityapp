import '../repositories/meeting_repository.dart';

class AcceptMeetingUseCase {
  final MeetingRepository repository;

  AcceptMeetingUseCase(this.repository);

  Future<void> execute(String id) {
    return repository.acceptMeeting(id);
  }
}
