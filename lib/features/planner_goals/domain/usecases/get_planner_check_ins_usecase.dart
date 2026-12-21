import '../entities/planner_check_in_entity.dart';
import '../repositories/planner_goals_repository.dart';

class GetPlannerCheckInsUseCase {
  final PlannerGoalsRepository repository;

  const GetPlannerCheckInsUseCase(this.repository);

  Future<PlannerCheckInPageEntity> call({String? goalId, int page = 1}) =>
      repository.getCheckIns(goalId: goalId, page: page);
}
