import 'package:unity/features/introduced_peers/data/datasources/introduced_peers_remote_data_source.dart';
import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/domain/entities/introducer_entity.dart';
import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';
import 'package:unity/features/introduced_peers/domain/repositories/introduced_peers_repository.dart';

class IntroducedPeersRepositoryImpl implements IntroducedPeersRepository {
  final IntroducedPeersRemoteDataSource remoteDataSource;

  IntroducedPeersRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<IntroducedPeerEntity>> getIntroducedPeers() {
    return remoteDataSource.getIntroducedPeers();
  }

  @override
  Future<IntroducerEntity?> getMyIntroducer() {
    return remoteDataSource.getMyIntroducer();
  }

  @override
  Future<List<TopIntroducerEntity>> getTopIntroducers() {
    return remoteDataSource.getTopIntroducers();
  }

  @override
  Future<IntroducedPeerEntity> introducePeer(String peerId) {
    return remoteDataSource.introducePeer(peerId);
  }
}
