import '../entities/planner_goal_entity.dart';
import '../repositories/planner_goals_repository.dart';

class ResolveCheckInMatchUseCase {
  final PlannerGoalsRepository repository;

  const ResolveCheckInMatchUseCase(this.repository);

  Future<PlannerGoalEntity> call(
    String goalId,
    String checkInId,
    String? dealId,
  ) => repository.resolveMatch(goalId, checkInId, dealId);
}
