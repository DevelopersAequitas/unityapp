import '../entities/discussion_session_entity.dart';
import '../repositories/discussion_rooms_repository.dart';

class InviteDiscussionGuestsUseCase {
  const InviteDiscussionGuestsUseCase(this._repository);
  final DiscussionRoomsRepository _repository;

  Future<DiscussionInvitesEntity> call(String id, List<String> peerIds) =>
      _repository.invite(id, peerIds);
}
