import 'package:unity/features/impact/domain/entities/impact_history.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class GetImpactHistoryUseCase {
  final ImpactRepository repository;

  GetImpactHistoryUseCase(this.repository);

  Future<List<ImpactHistory>> call() async {
    return await repository.getImpactHistory();
  }
}
