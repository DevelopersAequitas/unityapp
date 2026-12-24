import '../../../peers/domain/entities/peer_entity.dart';
import '../../domain/entities/discussion_failure.dart';
import '../../domain/repositories/discussion_peers_repository.dart';

class DiscussionPeersRepositoryImpl implements DiscussionPeersRepository {
  const DiscussionPeersRepositoryImpl(
    this._searchPeers, {
    this.canInvite = _yes,
    this.canInviteFreePeers = _yes,
  });

  /// Null when the Peer directory is not available.
  final Future<List<PeerEntity>> Function(String name)? _searchPeers;

  /// Set by admins, and checked again by the server.
  final bool Function() canInvite, canInviteFreePeers;

  static bool _yes() => true;

  @override
  Future<List<PeerEntity>> search(String name) async {
    if (!canInvite()) {
      throw const DiscussionFailure('Upgrade to Pro to invite Peers to a GD.');
    }
    final peers = await _searchPeers?.call(name) ?? const <PeerEntity>[];
    if (canInviteFreePeers() || peers.isEmpty) return peers;
    final pro = peers.where((peer) => peer.isPro).toList();
    if (pro.isEmpty) {
      throw const DiscussionFailure('Only Pro Peers can be invited to a GD.');
    }
    return pro;
  }
}
