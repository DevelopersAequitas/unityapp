import '../entities/planner_goal_entity.dart';
import '../entities/goal_params.dart';
import '../repositories/planner_goals_repository.dart';

class CreatePlannerGoalUseCase {
  final PlannerGoalsRepository repository;

  const CreatePlannerGoalUseCase(this.repository);

  Future<PlannerGoalEntity> call(SavePlannerGoalParams params) =>
      repository.createGoal(params);
}
