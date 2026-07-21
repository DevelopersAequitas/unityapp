import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/domain/repositories/introduced_peers_repository.dart';

class IntroducePeerUseCase {
  final IntroducedPeersRepository repository;

  IntroducePeerUseCase(this.repository);

  Future<IntroducedPeerEntity> call(String peerId) {
    return repository.introducePeer(peerId);
  }
}
