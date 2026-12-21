import '../entities/planner_milestone_entity.dart';
import '../repositories/planner_milestones_repository.dart';

class ReschedulePlannerMilestoneUseCase {
  final PlannerMilestonesRepository repository;

  const ReschedulePlannerMilestoneUseCase(this.repository);

  Future<PlannerMilestoneEntity> call(String id, DateTime date) =>
      repository.rescheduleMilestone(id, date);
}
