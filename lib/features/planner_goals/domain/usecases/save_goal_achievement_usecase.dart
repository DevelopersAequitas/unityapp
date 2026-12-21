import '../entities/planner_goal_entity.dart';
import '../entities/goal_params.dart';
import '../repositories/planner_goals_repository.dart';

class SaveGoalAchievementUseCase {
  final PlannerGoalsRepository repository;

  const SaveGoalAchievementUseCase(this.repository);

  Future<PlannerGoalEntity> call(String goalId, SaveAchievementParams params) =>
      repository.saveAchievement(goalId, params);
}
