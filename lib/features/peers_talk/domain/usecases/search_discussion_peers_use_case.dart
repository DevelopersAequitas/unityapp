import '../../../peers/domain/entities/peer_entity.dart';
import '../repositories/discussion_peers_repository.dart';

class SearchDiscussionPeersUseCase {
  const SearchDiscussionPeersUseCase(this._repository);
  final DiscussionPeersRepository _repository;

  Future<List<PeerEntity>> call(String name) => _repository.search(name);
}
