import '../entities/planner_task_entity.dart';
import '../repositories/planner_repository.dart';

class SnoozePlannerTaskUseCase {
  final PlannerRepository repository;

  const SnoozePlannerTaskUseCase(this.repository);

  Future<PlannerTaskEntity> call(String id) => repository.snoozeTask(id);
}
