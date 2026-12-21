import '../entities/planner_task_page_entity.dart';
import '../repositories/planner_repository.dart';

class GetPlannerTasksUseCase {
  final PlannerRepository repository;

  const GetPlannerTasksUseCase(this.repository);

  Future<PlannerTaskPageEntity> call({
    required PlannerTaskFilter filter,
    int page = 1,
  }) {
    return repository.getTasks(filter: filter, page: page);
  }
}
