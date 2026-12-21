import '../entities/planner_template.dart';
import '../repositories/planner_repository.dart';

class GetPlannerTemplatesUseCase {
  final PlannerRepository repository;

  const GetPlannerTemplatesUseCase(this.repository);

  Future<List<PlannerTemplate>> call() => repository.getTemplates();
}
