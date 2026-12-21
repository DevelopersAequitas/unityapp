import '../../domain/entities/goal_params.dart';
import '../../domain/entities/planner_check_in_entity.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../../domain/entities/planner_goal_page_entity.dart';
import '../../domain/repositories/planner_goals_repository.dart';
import '../datasources/planner_goals_remote_datasource.dart';
import '../models/planner_goal_request_model.dart';

class PlannerGoalsRepositoryImpl implements PlannerGoalsRepository {
  final PlannerGoalsRemoteDataSource remote;

  const PlannerGoalsRepositoryImpl({required this.remote});

  @override
  Future<PlannerGoalPageEntity> getGoals({
    required PlannerGoalFilter filter,
    int page = 1,
  }) async => (await remote.getGoals(filter.name, page)).toEntity();

  @override
  Future<PlannerGoalEntity> getGoal(String id) async =>
      (await remote.getGoal(id)).toEntity();

  @override
  Future<PlannerGoalEntity> createGoal(SavePlannerGoalParams params) async =>
      (await remote.createGoal(
        PlannerGoalRequestModel.save(params),
      )).toEntity();

  @override
  Future<PlannerGoalEntity> updateGoal(
    String id,
    SavePlannerGoalParams params,
  ) async => (await remote.updateGoal(
    id,
    PlannerGoalRequestModel.save(params),
  )).toEntity();

  @override
  Future<void> deleteGoal(String id) => remote.deleteGoal(id);

  @override
  Future<PlannerCheckInPageEntity> getCheckIns({
    String? goalId,
    int page = 1,
  }) async => (await remote.getCheckIns(goalId, page)).toEntity();

  @override
  Future<PlannerCheckInResult> addCheckIn(
    String goalId,
    AddCheckInParams params,
  ) async => (await remote.addCheckIn(
    goalId,
    PlannerGoalRequestModel.checkIn(params),
  )).toEntity();

  @override
  Future<PlannerGoalEntity> resolveMatch(
    String goalId,
    String checkInId,
    String? dealId,
  ) async => (await remote.resolveMatch(goalId, checkInId, dealId)).toEntity();

  @override
  Future<PlannerGoalEntity> submitReview(
    String goalId,
    SubmitReviewParams params,
  ) async => (await remote.submitReview(
    goalId,
    PlannerGoalRequestModel.review(params),
  )).toEntity();

  @override
  Future<PlannerGoalEntity> saveAchievement(
    String goalId,
    SaveAchievementParams params,
  ) async => (await remote.saveAchievement(
    goalId,
    PlannerGoalRequestModel.achievement(params),
  )).toEntity();
}
