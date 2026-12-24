import '../entities/discussion_session_entity.dart';
import '../repositories/live_invites_repository.dart';

class InviteLivePeersUseCase {
  const InviteLivePeersUseCase(this._repository);
  final LiveInvitesRepository _repository;

  Future<DiscussionInvitesEntity> call(List<String> peerIds) =>
      _repository.invite(peerIds);
}
