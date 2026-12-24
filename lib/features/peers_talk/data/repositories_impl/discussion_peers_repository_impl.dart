import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/repositories/discussion_peers_repository.dart';

class DiscussionPeersRepositoryImpl implements DiscussionPeersRepository {
  const DiscussionPeersRepositoryImpl(this._searchPeers);

  /// Null when the Peer directory is not available.
  final Future<List<PeerEntity>> Function(String name)? _searchPeers;

  @override
  Future<List<PeerEntity>> search(String name) async =>
      await _searchPeers?.call(name) ?? const [];
}
