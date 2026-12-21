import '../entities/planner_task_entity.dart';
import '../entities/save_planner_task_params.dart';
import '../repositories/planner_repository.dart';

class CreatePlannerTaskUseCase {
  final PlannerRepository repository;

  const CreatePlannerTaskUseCase(this.repository);

  Future<PlannerTaskEntity> call(SavePlannerTaskParams params) {
    return repository.createTask(params);
  }
}
