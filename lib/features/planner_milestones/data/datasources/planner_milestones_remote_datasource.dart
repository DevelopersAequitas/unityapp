import 'dart:io';
import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../activity_planner/data/models/planner_json.dart';
import '../../../activity_planner/data/models/planner_task_model.dart';
import '../models/planner_milestone_model.dart';

abstract class PlannerMilestonesRemoteDataSource {
  Future<PlannerMilestonePageModel> getMilestones(String view, int page);

  Future<PlannerMilestoneModel> create(Map<String, dynamic> body);

  Future<PlannerMilestoneModel> update(String id, Map<String, dynamic> body);

  Future<void> delete(String id);

  Future<PlannerMilestoneModel> achieve(String id, Map<String, dynamic> body);

  Future<PlannerMilestoneModel> reschedule(String id, String date);

  Future<PlannerTaskModel> addTask(String id, String title);

  Future<String> uploadFile(String path);
}

class PlannerMilestonesRemoteDataSourceImpl
    implements PlannerMilestonesRemoteDataSource {
  static const int _pageSize = 20;

  final DioClient dioClient;

  const PlannerMilestonesRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<PlannerMilestonePageModel> getMilestones(String view, int page) async {
    final response = await dioClient.dio.get(
      ApiEndpoints.plannerMilestones,
      queryParameters: {'view': view, 'page': page, 'per_page': _pageSize},
    );
    return PlannerMilestonePageModel.fromJson(
      PlannerJson.unwrap(response.data),
    );
  }

  @override
  Future<PlannerMilestoneModel> create(Map<String, dynamic> body) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerMilestones,
      data: body,
    );
    return PlannerMilestoneModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerMilestoneModel> update(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await dioClient.dio.patch(
      ApiEndpoints.plannerMilestone(id),
      data: body,
    );
    return PlannerMilestoneModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<void> delete(String id) async {
    await dioClient.dio.delete(ApiEndpoints.plannerMilestone(id));
  }

  @override
  Future<PlannerMilestoneModel> achieve(
    String id,
    Map<String, dynamic> body,
  ) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerMilestoneAchieve(id),
      data: body,
    );
    return PlannerMilestoneModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerMilestoneModel> reschedule(String id, String date) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerMilestoneReschedule(id),
      data: {'target_date': date},
    );
    return PlannerMilestoneModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<PlannerTaskModel> addTask(String id, String title) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerMilestoneTasks(id),
      data: {'title': title},
    );
    return PlannerTaskModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<String> uploadFile(String path) async {
    final name = path.split(RegExp(r'[/\\]')).last;
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(File(path).path, filename: name),
    });
    final r = await dioClient.dio.post(
      ApiEndpoints.fileUpload,
      data: form,
      options: Options(
        sendTimeout: const Duration(minutes: 3),
        receiveTimeout: const Duration(minutes: 3),
      ),
    );
    final data = PlannerJson.unwrap(r.data);
    final url = data['url'] ?? data['file_url'] ?? data['path'];
    if (url == null) throw const FormatException('Upload returned no file');
    return url.toString();
  }
}
