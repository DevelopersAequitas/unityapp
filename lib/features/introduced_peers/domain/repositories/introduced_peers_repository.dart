import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/domain/entities/introducer_entity.dart';
import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';

abstract class IntroducedPeersRepository {
  Future<List<IntroducedPeerEntity>> getIntroducedPeers();
  Future<IntroducerEntity?> getMyIntroducer();
  Future<List<TopIntroducerEntity>> getTopIntroducers();
  Future<IntroducedPeerEntity> introducePeer(String peerId);
}
