import '../entities/planner_check_in_entity.dart';
import '../entities/goal_params.dart';
import '../repositories/planner_goals_repository.dart';

class AddPlannerCheckInUseCase {
  final PlannerGoalsRepository repository;

  const AddPlannerCheckInUseCase(this.repository);

  Future<PlannerCheckInResult> call(String goalId, AddCheckInParams params) =>
      repository.addCheckIn(goalId, params);
}
