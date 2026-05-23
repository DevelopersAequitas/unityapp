import '../entities/p2p_meeting.dart';
import '../repositories/p2p_meeting_repository.dart';

class GetP2PMeetingsUseCase {
  final P2PMeetingRepository repository;

  const GetP2PMeetingsUseCase(this.repository);

  Future<List<P2PMeeting>> execute({required String filter}) {
    return repository.getP2PMeetings(filter: filter);
  }
}
