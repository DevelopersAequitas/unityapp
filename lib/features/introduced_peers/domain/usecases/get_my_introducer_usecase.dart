import 'package:unity/features/introduced_peers/domain/entities/introducer_entity.dart';
import 'package:unity/features/introduced_peers/domain/repositories/introduced_peers_repository.dart';

class GetMyIntroducerUseCase {
  final IntroducedPeersRepository repository;

  GetMyIntroducerUseCase(this.repository);

  Future<IntroducerEntity?> call() {
    return repository.getMyIntroducer();
  }
}
