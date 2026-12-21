import '../entities/goal_params.dart';
import '../entities/planner_check_in_entity.dart';
import '../entities/planner_goal_entity.dart';
import '../entities/planner_goal_enums.dart';
import '../entities/planner_goal_page_entity.dart';

abstract class PlannerGoalsRepository {
  Future<PlannerGoalPageEntity> getGoals({
    required PlannerGoalFilter filter,
    int page = 1,
  });

  Future<PlannerGoalEntity> getGoal(String id);

  Future<PlannerGoalEntity> createGoal(SavePlannerGoalParams params);

  Future<PlannerGoalEntity> updateGoal(String id, SavePlannerGoalParams params);

  Future<void> deleteGoal(String id);

  Future<PlannerCheckInPageEntity> getCheckIns({String? goalId, int page = 1});

  Future<PlannerCheckInResult> addCheckIn(
    String goalId,
    AddCheckInParams params,
  );

  /// Links a manual entry to a Peers deal, or keeps it separate when null.
  Future<PlannerGoalEntity> resolveMatch(
    String goalId,
    String checkInId,
    String? dealId,
  );

  Future<PlannerGoalEntity> submitReview(
    String goalId,
    SubmitReviewParams params,
  );

  /// Confirms the result and saves the private achievement.
  Future<PlannerGoalEntity> saveAchievement(
    String goalId,
    SaveAchievementParams params,
  );
}
