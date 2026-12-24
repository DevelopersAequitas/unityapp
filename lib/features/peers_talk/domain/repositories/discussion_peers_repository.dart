import '../../../peers/domain/entities/peer_entity.dart';

abstract class DiscussionPeersRepository {
  Future<List<PeerEntity>> search(String name);
}
