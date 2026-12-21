import '../repositories/planner_goals_repository.dart';

class DeletePlannerGoalUseCase {
  final PlannerGoalsRepository repository;

  const DeletePlannerGoalUseCase(this.repository);

  Future<void> call(String id) => repository.deleteGoal(id);
}
