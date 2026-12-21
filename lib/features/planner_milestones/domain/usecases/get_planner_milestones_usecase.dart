import '../entities/planner_milestone_page_entity.dart';
import '../repositories/planner_milestones_repository.dart';

class GetPlannerMilestonesUseCase {
  final PlannerMilestonesRepository repository;

  const GetPlannerMilestonesUseCase(this.repository);

  Future<PlannerMilestonePageEntity> call({
    required PlannerMilestoneView view,
    int page = 1,
  }) => repository.getMilestones(view: view, page: page);
}
