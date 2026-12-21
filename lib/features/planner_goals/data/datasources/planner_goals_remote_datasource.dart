import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../activity_planner/data/models/planner_json.dart';
import '../models/planner_check_in_model.dart';
import '../models/planner_goal_model.dart';

abstract class PlannerGoalsRemoteDataSource {
  Future<PlannerGoalPageModel> getGoals(String filter, int page);

  Future<PlannerGoalModel> getGoal(String id);

  Future<PlannerGoalModel> createGoal(Map<String, dynamic> body);

  Future<PlannerGoalModel> updateGoal(String id, Map<String, dynamic> body);

  Future<void> deleteGoal(String id);

  Future<PlannerCheckInPageModel> getCheckIns(String? goalId, int page);

  Future<PlannerCheckInResultModel> addCheckIn(
    String id,
    Map<String, dynamic> body,
  );

  Future<PlannerGoalModel> resolveMatch(
    String id,
    String checkInId,
    String? dealId,
  );

  Future<PlannerGoalModel> submitReview(String id, Map<String, dynamic> body);

  Future<PlannerGoalModel> saveAchievement(
    String id,
    Map<String, dynamic> body,
  );
}

class PlannerGoalsRemoteDataSourceImpl implements PlannerGoalsRemoteDataSource {
  static const int _pageSize = 20;

  final DioClient dioClient;

  const PlannerGoalsRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<PlannerGoalPageModel> getGoals(String filter, int page) async {
    final r = await dioClient.dio.get(
      ApiEndpoints.plannerGoals,
      queryParameters: {'filter': filter, 'page': page, 'per_page': _pageSize},
    );
    return PlannerGoalPageModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerGoalModel> getGoal(String id) async {
    final r = await dioClient.dio.get(ApiEndpoints.plannerGoal(id));
    return PlannerGoalModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerGoalModel> createGoal(Map<String, dynamic> body) async {
    final r = await dioClient.dio.post(ApiEndpoints.plannerGoals, data: body);
    return PlannerGoalModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerGoalModel> updateGoal(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await dioClient.dio.patch(
      ApiEndpoints.plannerGoal(id),
      data: body,
    );
    return PlannerGoalModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<void> deleteGoal(String id) async {
    await dioClient.dio.delete(ApiEndpoints.plannerGoal(id));
  }

  @override
  Future<PlannerCheckInPageModel> getCheckIns(String? goalId, int page) async {
    final r = await dioClient.dio.get(
      goalId == null
          ? ApiEndpoints.plannerCheckIns
          : ApiEndpoints.plannerGoalCheckIns(goalId),
      queryParameters: {'page': page, 'per_page': _pageSize},
    );
    return PlannerCheckInPageModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerCheckInResultModel> addCheckIn(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerGoalCheckIns(id),
      data: body,
    );
    return PlannerCheckInResultModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerGoalModel> resolveMatch(
    String id,
    String checkInId,
    String? dealId,
  ) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerGoalCheckInMatch(id, checkInId),
      data: {'deal_id': dealId},
    );
    return PlannerGoalModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerGoalModel> submitReview(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerGoalReviews(id),
      data: body,
    );
    return PlannerGoalModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerGoalModel> saveAchievement(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerGoalAchievement(id),
      data: body,
    );
    return PlannerGoalModel(PlannerJson.unwrap(r.data));
  }
}
