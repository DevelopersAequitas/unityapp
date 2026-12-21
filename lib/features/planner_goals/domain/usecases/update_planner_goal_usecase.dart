import '../entities/planner_goal_entity.dart';
import '../entities/goal_params.dart';
import '../repositories/planner_goals_repository.dart';

class UpdatePlannerGoalUseCase {
  final PlannerGoalsRepository repository;

  const UpdatePlannerGoalUseCase(this.repository);

  Future<PlannerGoalEntity> call(String id, SavePlannerGoalParams params) =>
      repository.updateGoal(id, params);
}
