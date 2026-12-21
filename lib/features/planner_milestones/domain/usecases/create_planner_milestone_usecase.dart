import '../entities/planner_milestone_entity.dart';
import '../entities/milestone_params.dart';
import '../repositories/planner_milestones_repository.dart';

class CreatePlannerMilestoneUseCase {
  final PlannerMilestonesRepository repository;

  const CreatePlannerMilestoneUseCase(this.repository);

  Future<PlannerMilestoneEntity> call(SavePlannerMilestoneParams params) =>
      repository.createMilestone(params);
}
