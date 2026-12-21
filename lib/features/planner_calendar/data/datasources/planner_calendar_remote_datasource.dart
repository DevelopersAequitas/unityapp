import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../models/planner_calendar_event_model.dart';

abstract class PlannerCalendarRemoteDataSource {
  Future<List<PlannerCalendarEventModel>> getEvents(
    String fromDate,
    String toDate,
  );
}

class PlannerCalendarRemoteDataSourceImpl
    implements PlannerCalendarRemoteDataSource {
  final DioClient dioClient;

  const PlannerCalendarRemoteDataSourceImpl({required this.dioClient});

  @override
  Future<List<PlannerCalendarEventModel>> getEvents(
    String fromDate,
    String toDate,
  ) async {
    final response = await dioClient.dio.get(
      ApiEndpoints.plannerCalendar,
      queryParameters: {
        'from': fromDate,
        'to': toDate,
        'utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
      },
    );
    final raw = response.data;
    final data = raw is Map<String, dynamic> ? raw['data'] ?? raw : raw;
    final items = data is Map<String, dynamic> ? data['items'] : data;
    if (items is! List)
      throw const FormatException('Unexpected calendar response');
    return items
        .whereType<Map<String, dynamic>>()
        .map(PlannerCalendarEventModel.fromJson)
        .whereType<PlannerCalendarEventModel>()
        .toList();
  }
}
