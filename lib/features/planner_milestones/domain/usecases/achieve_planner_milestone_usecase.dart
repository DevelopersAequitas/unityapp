import '../entities/planner_milestone_entity.dart';
import '../entities/milestone_params.dart';
import '../repositories/planner_milestones_repository.dart';

class AchievePlannerMilestoneUseCase {
  final PlannerMilestonesRepository repository;

  const AchievePlannerMilestoneUseCase(this.repository);

  Future<PlannerMilestoneEntity> call(
    String id,
    AchieveMilestoneParams params,
  ) => repository.achieveMilestone(id, params);
}
