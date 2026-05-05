import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class GetImpactLeaderboardUseCase {
  final ImpactRepository repository;

  GetImpactLeaderboardUseCase(this.repository);

  Future<List<ImpactMember>> call() async {
    return await repository.getImpactLeaderboard();
  }
}
