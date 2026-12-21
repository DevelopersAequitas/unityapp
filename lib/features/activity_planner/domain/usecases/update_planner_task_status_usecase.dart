import '../entities/planner_task_entity.dart';
import '../repositories/planner_repository.dart';

class UpdatePlannerTaskStatusUseCase {
  final PlannerRepository repository;

  const UpdatePlannerTaskStatusUseCase(this.repository);

  Future<PlannerTaskEntity> call(String id, PlannerTaskStatus status) {
    return repository.updateTaskStatus(id, status);
  }
}
