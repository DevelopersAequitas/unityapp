import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/features/introduced_peers/domain/repositories/introduced_peers_repository.dart';

class GetIntroducedPeersUseCase {
  final IntroducedPeersRepository repository;

  GetIntroducedPeersUseCase(this.repository);

  Future<List<IntroducedPeerEntity>> call() {
    return repository.getIntroducedPeers();
  }
}
