import '../repositories/live_invites_repository.dart';

class MessageLivePeersUseCase {
  const MessageLivePeersUseCase(this._repository);
  final LiveInvitesRepository _repository;

  Future<int> call(Set<String> peerIds) => _repository.message(peerIds);
}
