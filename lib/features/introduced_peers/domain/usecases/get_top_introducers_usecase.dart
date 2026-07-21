import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';
import 'package:unity/features/introduced_peers/domain/repositories/introduced_peers_repository.dart';

class GetTopIntroducersUseCase {
  final IntroducedPeersRepository repository;

  GetTopIntroducersUseCase(this.repository);

  Future<List<TopIntroducerEntity>> call() {
    return repository.getTopIntroducers();
  }
}
