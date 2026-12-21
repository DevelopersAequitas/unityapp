import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../entities/milestone_params.dart';
import '../entities/planner_milestone_entity.dart';
import '../entities/planner_milestone_page_entity.dart';

abstract class PlannerMilestonesRepository {
  Future<PlannerMilestonePageEntity> getMilestones({
    required PlannerMilestoneView view,
    int page = 1,
  });

  Future<PlannerMilestoneEntity> createMilestone(SavePlannerMilestoneParams p);

  Future<PlannerMilestoneEntity> updateMilestone(
    String id,
    SavePlannerMilestoneParams p,
  );

  Future<void> deleteMilestone(String id);

  Future<PlannerMilestoneEntity> achieveMilestone(
    String id,
    AchieveMilestoneParams p,
  );

  Future<PlannerMilestoneEntity> rescheduleMilestone(String id, DateTime date);

  /// Creates a task that belongs to the milestone.
  Future<PlannerTaskEntity> addTask(String id, String title);

  /// Uploads a proof file and returns its URL.
  Future<String> uploadEvidence(String filePath);
}
