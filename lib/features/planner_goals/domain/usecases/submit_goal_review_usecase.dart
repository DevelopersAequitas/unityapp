import '../entities/planner_goal_entity.dart';
import '../entities/goal_params.dart';
import '../repositories/planner_goals_repository.dart';

class SubmitGoalReviewUseCase {
  final PlannerGoalsRepository repository;

  const SubmitGoalReviewUseCase(this.repository);

  Future<PlannerGoalEntity> call(String goalId, SubmitReviewParams params) =>
      repository.submitReview(goalId, params);
}
