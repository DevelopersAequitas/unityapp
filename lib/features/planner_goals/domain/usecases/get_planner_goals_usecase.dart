import '../entities/planner_goal_page_entity.dart';
import '../entities/planner_goal_enums.dart';
import '../repositories/planner_goals_repository.dart';

class GetPlannerGoalsUseCase {
  final PlannerGoalsRepository repository;

  const GetPlannerGoalsUseCase(this.repository);

  Future<PlannerGoalPageEntity> call({
    required PlannerGoalFilter filter,
    int page = 1,
  }) => repository.getGoals(filter: filter, page: page);
}
