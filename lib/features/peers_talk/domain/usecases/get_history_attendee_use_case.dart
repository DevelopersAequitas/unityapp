import '../../../peers/domain/entities/peer_entity.dart';
import '../repositories/discussion_history_repository.dart';

class GetHistoryAttendeeUseCase {
  const GetHistoryAttendeeUseCase(this._repository);
  final DiscussionHistoryRepository _repository;

  Future<PeerEntity> call(PeerEntity attendee) =>
      _repository.getAttendee(attendee);
}
