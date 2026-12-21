import '../entities/planner_milestone_entity.dart';
import '../entities/milestone_params.dart';
import '../repositories/planner_milestones_repository.dart';

class UpdatePlannerMilestoneUseCase {
  final PlannerMilestonesRepository repository;

  const UpdatePlannerMilestoneUseCase(this.repository);

  Future<PlannerMilestoneEntity> call(
    String id,
    SavePlannerMilestoneParams params,
  ) => repository.updateMilestone(id, params);
}
