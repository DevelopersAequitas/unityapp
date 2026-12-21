import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../repositories/planner_milestones_repository.dart';

class AddMilestoneTaskUseCase {
  final PlannerMilestonesRepository repository;

  const AddMilestoneTaskUseCase(this.repository);

  Future<PlannerTaskEntity> call(String id, String title) =>
      repository.addTask(id, title);
}
