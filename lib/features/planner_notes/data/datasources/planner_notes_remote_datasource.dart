import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../../activity_planner/data/models/planner_task_model.dart';
import '../models/planner_ai_text.dart';
import '../models/planner_note_model.dart';
import '../models/planner_note_page_model.dart';

abstract class PlannerNotesRemoteDataSource {
  Future<PlannerNotePageModel> getNotes({
    required String filter,
    required String query,
    required int page,
  });

  Future<PlannerNoteModel> createNote(Map<String, dynamic> body);

  Future<PlannerNoteModel> updateNote(String id, Map<String, dynamic> body);

  Future<void> deleteNote(String id);

  Future<String> summarize({required String title, required String text});

  Future<PlannerTaskModel> createTaskFromActionItem(
    String noteId,
    String itemId,
  );
}

class PlannerNotesRemoteDataSourceImpl implements PlannerNotesRemoteDataSource {
  static const int _pageSize = 20;

  final DioClient dioClient;

  const PlannerNotesRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<PlannerNotePageModel> getNotes({
    required String filter,
    required String query,
    required int page,
  }) async {
    final response = await dioClient.dio.get(
      ApiEndpoints.plannerNotes,
      queryParameters: {
        'filter': filter,
        if (query.isNotEmpty) 'q': query,
        'page': page,
        'per_page': _pageSize,
      },
    );
    return PlannerNotePageModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<PlannerNoteModel> createNote(Map<String, dynamic> body) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.plannerNotes,
      data: body,
    );
    return PlannerNoteModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<PlannerNoteModel> updateNote(
    String id,
    Map<String, dynamic> body,
  ) async {
    final response = await dioClient.dio.patch(
      ApiEndpoints.plannerNote(id),
      data: body,
    );
    return PlannerNoteModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<void> deleteNote(String id) async {
    await dioClient.dio.delete(ApiEndpoints.plannerNote(id));
  }

  @override
  Future<PlannerTaskModel> createTaskFromActionItem(
    String noteId,
    String itemId,
  ) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.plannerNoteActionItemTask(noteId, itemId),
    );
    return PlannerTaskModel.fromJson(_unwrap(response.data));
  }

  @override
  Future<String> summarize({
    required String title,
    required String text,
  }) async {
    final response = await dioClient.dio.post(
      ApiEndpoints.aiSummarizeNote,
      data: {'title': title, 'text': text},
      options: _aiOptions,
    );
    return PlannerAiText.read(response.data, const ['summary', 'text']);
  }

  static final Options _aiOptions = Options(
    sendTimeout: const Duration(seconds: 60),
    receiveTimeout: const Duration(seconds: 90),
  );

  Map<String, dynamic> _unwrap(dynamic raw) {
    if (raw is Map<String, dynamic>) {
      final inner = raw['data'];
      if (inner is Map<String, dynamic>) return inner;
      return raw;
    }
    throw const FormatException('Unexpected notes response');
  }
}
