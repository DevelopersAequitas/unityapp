import '../repositories/meeting_repository.dart';
import '../entities/meeting.dart';

class GetPendingMeetingsUseCase {
  final MeetingRepository repository;

  GetPendingMeetingsUseCase(this.repository);

  Future<List<Meeting>> execute({int page = 1}) {
    return repository.getPendingMeetings(page: page);
  }
}
