import '../repositories/meeting_repository.dart';
import '../entities/meeting.dart';

class GetSentMeetingsUseCase {
  final MeetingRepository repository;

  GetSentMeetingsUseCase(this.repository);

  Future<List<Meeting>> execute({int page = 1}) {
    return repository.getSentMeetings(page: page);
  }
}
