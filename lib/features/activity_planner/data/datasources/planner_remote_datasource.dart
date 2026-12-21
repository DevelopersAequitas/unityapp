import 'dart:io';

import 'package:dio/dio.dart';

import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/planner_template.dart';
import '../models/planner_json.dart';
import '../models/planner_task_model.dart';
import '../models/planner_task_page_model.dart';
import '../models/planner_template_model.dart';
import '../models/planner_today_model.dart';

abstract class PlannerRemoteDataSource {
  Future<PlannerTodayModel> getToday(String dateOnly, DateTime fallbackDate);

  Future<PlannerTaskPageModel> getTasks({
    required String filter,
    required int page,
  });

  Future<PlannerTaskModel> createTask(Map<String, dynamic> body);

  Future<PlannerTaskModel> updateTask(String id, Map<String, dynamic> body);

  Future<PlannerTaskModel> updateTaskStatus(String id, String status);

  Future<void> deleteTask(String id);

  Future<PlannerTaskModel> snoozeTask(String id);

  Future<PlannerTaskModel> rescheduleTask(String id, Map<String, dynamic> body);

  /// The suggestions turned on in the admin panel, in the order to show them.
  Future<List<PlannerTemplate>> getTemplates();

  /// Returns the stored file URL.
  Future<String> uploadFile(String path);
}

class PlannerRemoteDataSourceImpl implements PlannerRemoteDataSource {
  static const int _pageSize = 20;

  final DioClient dioClient;

  const PlannerRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<PlannerTodayModel> getToday(
    String dateOnly,
    DateTime fallbackDate,
  ) async {
    final response = await dioClient.dio.get(
      ApiEndpoints.plannerToday,
      queryParameters: {
        'date': dateOnly,
        'utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
      },
    );
    return PlannerTodayModel.fromJson(
      _unwrap(response.data),
      fallbackDate: fallbackDate,
    );
  }

  @override
  Future<PlannerTaskPageModel> getTasks({
    required String filter,
    required int page,
  }) async {
    final response = await dioClient.dio.get(
      ApiEndpoints.plannerTasks,
      queryParameters: {'status': filter, 'page': page, 'per_page': _pageSize},
    );
    return PlannerTaskPageModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<PlannerTaskModel> createTask(Map<String, dynamic> body) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.plannerTasks,
      data: body,
    );
    return PlannerTaskModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<PlannerTaskModel> updateTask(
    String id,
    Map<String, dynamic> body,
  ) async {
    final response = await dioClient.dio.patch(
      ApiEndpoints.plannerTask(id),
      data: body,
    );
    return PlannerTaskModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<PlannerTaskModel> updateTaskStatus(String id, String status) async {
    final response = await dioClient.dio.patch(
      ApiEndpoints.plannerTaskStatus(id),
      data: {'status': status},
    );
    return PlannerTaskModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<void> deleteTask(String id) async {
    await dioClient.dio.delete(ApiEndpoints.plannerTask(id));
  }

  @override
  Future<PlannerTaskModel> snoozeTask(String id) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.plannerTaskSnooze(id),
      data: {'minutes': 10},
    );
    return PlannerTaskModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<PlannerTaskModel> rescheduleTask(
    String id,
    Map<String, dynamic> body,
  ) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.plannerTaskReschedule(id),
      data: body,
    );
    return PlannerTaskModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<List<PlannerTemplate>> getTemplates() async {
    final response = await dioClient.dio.get(ApiEndpoints.plannerTemplates);
    final raw = response.data;
    final list = raw is Map ? raw['data'] : raw;
    return [
      for (final item in PlannerJson.maps(list))
        ?PlannerTemplateModel.fromJson(item),
    ];
  }

  @override
  Future<String> uploadFile(String path) async {
    final name = path.split(RegExp(r'[/\\]')).last;
    final form = FormData.fromMap({
      'file': await MultipartFile.fromFile(File(path).path, filename: name),
    });
    final response = await dioClient.dio.post(
      ApiEndpoints.fileUpload,
      data: form,
      options: Options(
        sendTimeout: const Duration(minutes: 3),
        receiveTimeout: const Duration(minutes: 3),
      ),
    );
    final data = _unwrap(response.data);
    final url = data['url'] ?? data['file_url'] ?? data['path'];
    if (url == null) throw const FormatException('Upload returned no file');
    return url.toString();
  }

  Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'];
      if (inner is Map<String, dynamic>) return inner;
      return raw;
    }
    throw const FormatException('Unexpected planner response');
  }
}
