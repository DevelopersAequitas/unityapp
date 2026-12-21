import '../repositories/planner_milestones_repository.dart';

class DeletePlannerMilestoneUseCase {
  final PlannerMilestonesRepository repository;

  const DeletePlannerMilestoneUseCase(this.repository);

  Future<void> call(String id) => repository.deleteMilestone(id);
}
