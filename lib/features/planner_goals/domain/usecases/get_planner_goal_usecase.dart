import '../entities/planner_goal_entity.dart';
import '../repositories/planner_goals_repository.dart';

class GetPlannerGoalUseCase {
  final PlannerGoalsRepository repository;

  const GetPlannerGoalUseCase(this.repository);

  Future<PlannerGoalEntity> call(String id) => repository.getGoal(id);
}
