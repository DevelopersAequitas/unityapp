import 'package:unity/features/impact/domain/repositories/impact_repository.dart';

class GetImpactActionsUseCase {
  final ImpactRepository repository;

  GetImpactActionsUseCase(this.repository);

  Future<List<String>> call() async {
    return await repository.fetchImpactActions();
  }
}
