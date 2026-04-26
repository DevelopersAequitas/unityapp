import '../repositories/meeting_repository.dart';
import '../entities/meeting.dart';

class GetMeetingHistoryUseCase {
  final MeetingRepository repository;

  GetMeetingHistoryUseCase(this.repository);

  Future<List<Meeting>> execute() {
    return repository.getMeetingHistory();
  }
}
