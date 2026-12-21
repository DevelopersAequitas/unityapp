import '../../features/planner_goals/data/datasources/planner_goals_remote_datasource.dart';
import '../../features/planner_goals/data/repositories_impl/planner_goals_repository_impl.dart';
import '../../features/planner_goals/domain/usecases/get_planner_goals_usecase.dart';
import '../../features/planner_goals/domain/usecases/get_planner_goal_usecase.dart';
import '../../features/planner_goals/domain/usecases/create_planner_goal_usecase.dart';
import '../../features/planner_goals/domain/usecases/update_planner_goal_usecase.dart';
import '../../features/planner_goals/domain/usecases/delete_planner_goal_usecase.dart';
import '../../features/planner_goals/domain/usecases/get_planner_check_ins_usecase.dart';
import '../../features/planner_goals/domain/usecases/add_planner_check_in_usecase.dart';
import '../../features/planner_goals/domain/usecases/resolve_check_in_match_usecase.dart';
import '../../features/planner_goals/domain/usecases/submit_goal_review_usecase.dart';
import '../../features/planner_goals/domain/usecases/save_goal_achievement_usecase.dart';
import '../network/dio_client.dart';

class PlannerGoalsDependencies {
  final GetPlannerGoalsUseCase getGoals;
  final GetPlannerGoalUseCase getGoal;
  final CreatePlannerGoalUseCase createGoal;
  final UpdatePlannerGoalUseCase updateGoal;
  final DeletePlannerGoalUseCase deleteGoal;
  final GetPlannerCheckInsUseCase getCheckIns;
  final AddPlannerCheckInUseCase addCheckIn;
  final ResolveCheckInMatchUseCase resolveMatch;
  final SubmitGoalReviewUseCase submitReview;
  final SaveGoalAchievementUseCase saveAchievement;

  const PlannerGoalsDependencies._({
    required this.getGoals,
    required this.getGoal,
    required this.createGoal,
    required this.updateGoal,
    required this.deleteGoal,
    required this.getCheckIns,
    required this.addCheckIn,
    required this.resolveMatch,
    required this.submitReview,
    required this.saveAchievement,
  });

  factory PlannerGoalsDependencies.create(DioClient dioClient) {
    final repository = PlannerGoalsRepositoryImpl(
      remote: PlannerGoalsRemoteDataSourceImpl(dioClient: dioClient),
    );
    return PlannerGoalsDependencies._(
      getGoals: GetPlannerGoalsUseCase(repository),
      getGoal: GetPlannerGoalUseCase(repository),
      createGoal: CreatePlannerGoalUseCase(repository),
      updateGoal: UpdatePlannerGoalUseCase(repository),
      deleteGoal: DeletePlannerGoalUseCase(repository),
      getCheckIns: GetPlannerCheckInsUseCase(repository),
      addCheckIn: AddPlannerCheckInUseCase(repository),
      resolveMatch: ResolveCheckInMatchUseCase(repository),
      submitReview: SubmitGoalReviewUseCase(repository),
      saveAchievement: SaveGoalAchievementUseCase(repository),
    );
  }
}
