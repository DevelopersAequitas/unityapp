import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../activity_planner/data/models/planner_json.dart';
import '../../domain/entities/vision_entities.dart';
import '../models/roadmap_model.dart';
import '../models/vision_models.dart';

abstract class PlannerVisionRemoteDataSource {
  Future<RoadmapModel> getRoadmap();

  Future<RoadmapModel> updateRoadmap(Map<String, dynamic> body);

  Future<VisionOverviewModel> getOverview();

  Future<List<VisionEntryModel>> getEntries(VisionEntryKind kind);

  Future<VisionEntryModel> saveEntry(
    VisionEntryKind kind,
    String? id,
    Map<String, String> fields,
  );

  Future<void> deleteEntry(VisionEntryKind kind, String id);

  Future<VisionBoardModel> getBoard();

  Future<VisionBoardModel> assignPriority(Map<String, dynamic> body);

  Future<VisionBoardModel> removePriority(String id);

  Future<VisionPriorityModel> savePrioritySection(
    String id,
    String section,
    Map<String, String> fields,
  );

  Future<VisionPriorityModel> createNextActionTask(String id, bool addToToday);
}

class PlannerVisionRemoteDataSourceImpl
    implements PlannerVisionRemoteDataSource {
  final DioClient dioClient;

  const PlannerVisionRemoteDataSourceImpl({required this.dioClient});

  String _collection(VisionEntryKind kind) {
    switch (kind) {
      case VisionEntryKind.profile:
        return ApiEndpoints.plannerVisionProfile;
      case VisionEntryKind.timeline:
        return ApiEndpoints.plannerVisionTimeline;
      case VisionEntryKind.lesson:
        return ApiEndpoints.plannerVisionLessons;
      case VisionEntryKind.regret:
        return ApiEndpoints.plannerVisionRegrets;
      case VisionEntryKind.idea:
        return ApiEndpoints.plannerVisionIdeas;
    }
  }

  String _item(VisionEntryKind kind, String id) {
    switch (kind) {
      case VisionEntryKind.timeline:
        return ApiEndpoints.plannerVisionTimelineEntry(id);
      case VisionEntryKind.lesson:
        return ApiEndpoints.plannerVisionLesson(id);
      case VisionEntryKind.regret:
        return ApiEndpoints.plannerVisionRegret(id);
      case VisionEntryKind.idea:
        return ApiEndpoints.plannerVisionIdea(id);
      case VisionEntryKind.profile:
        return ApiEndpoints.plannerVisionProfile;
    }
  }

  @override
  Future<RoadmapModel> getRoadmap() async {
    final r = await dioClient.dio.get(ApiEndpoints.plannerVisionRoadmap);
    return RoadmapModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<RoadmapModel> updateRoadmap(Map<String, dynamic> body) async {
    final r = await dioClient.dio.patch(
      ApiEndpoints.plannerVisionRoadmap,
      data: body,
    );
    return RoadmapModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<VisionOverviewModel> getOverview() async {
    final r = await dioClient.dio.get(ApiEndpoints.plannerVisionOverview);
    return VisionOverviewModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<List<VisionEntryModel>> getEntries(VisionEntryKind kind) async {
    final r = await dioClient.dio.get(_collection(kind));
    final data = PlannerJson.unwrap(r.data);
    if (kind == VisionEntryKind.profile) {
      final model = VisionEntryModel(data);
      // The profile is one record for each member and has no id.
      return data.isNotEmpty ? [model] : const [];
    }
    return PlannerJson.maps(data['items']).map(VisionEntryModel.new).toList();
  }

  @override
  Future<VisionEntryModel> saveEntry(
    VisionEntryKind kind,
    String? id,
    Map<String, String> fields,
  ) async {
    final dio = dioClient.dio;
    final response = kind == VisionEntryKind.profile
        ? await dio.put(_collection(kind), data: fields)
        : id == null
        ? await dio.post(_collection(kind), data: fields)
        : await dio.patch(_item(kind, id), data: fields);
    return VisionEntryModel(PlannerJson.unwrap(response.data));
  }

  @override
  Future<void> deleteEntry(VisionEntryKind kind, String id) async {
    await dioClient.dio.delete(_item(kind, id));
  }

  @override
  Future<VisionBoardModel> getBoard() async {
    final r = await dioClient.dio.get(ApiEndpoints.plannerVisionBoard);
    return VisionBoardModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<VisionBoardModel> assignPriority(Map<String, dynamic> body) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerVisionPriorities,
      data: body,
    );
    return VisionBoardModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<VisionBoardModel> removePriority(String id) async {
    final r = await dioClient.dio.delete(
      ApiEndpoints.plannerVisionPriority(id),
    );
    return VisionBoardModel.fromJson(PlannerJson.unwrap(r.data));
  }

  @override
  Future<VisionPriorityModel> savePrioritySection(
    String id,
    String section,
    Map<String, String> fields,
  ) async {
    final r = await dioClient.dio.patch(
      ApiEndpoints.plannerVisionPriority(id),
      data: {section: fields},
    );
    return VisionPriorityModel(PlannerJson.unwrap(r.data));
  }

  @override
  Future<VisionPriorityModel> createNextActionTask(
    String id,
    bool addToToday,
  ) async {
    final r = await dioClient.dio.post(
      ApiEndpoints.plannerVisionPriorityTask(id),
      data: {
        'add_to_today': addToToday,
        'utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
      },
    );
    return VisionPriorityModel(PlannerJson.unwrap(r.data));
  }
}
