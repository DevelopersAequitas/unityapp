import '../entities/planner_task_entity.dart';
import '../entities/save_planner_task_params.dart';
import '../repositories/planner_repository.dart';

class UpdatePlannerTaskUseCase {
  final PlannerRepository repository;

  const UpdatePlannerTaskUseCase(this.repository);

  Future<PlannerTaskEntity> call(String id, SavePlannerTaskParams params) {
    return repository.updateTask(id, params);
  }
}
