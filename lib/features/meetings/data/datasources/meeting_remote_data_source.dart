import 'dart:convert';
import 'package:unity/services/api_service.dart';
import '../models/meeting_model.dart';

abstract class MeetingRemoteDataSource {
  Future<List<MeetingModel>> getSentMeetings({int page = 1});
  Future<List<MeetingModel>> getPendingMeetings({int page = 1, String? status});
  Future<void> acceptMeeting(String id);
  Future<void> rejectMeeting(String id);
  Future<void> rescheduleMeeting(String id, String newScheduledAt, String newPlace, String reason);
  Future<void> approveReschedule(String rescheduleRequestId);
  Future<void> rejectReschedule(String rescheduleRequestId);
  Future<void> createMeeting({
    required String requesteeId,
    required String scheduledAt,
    required String place,
    required String message,
  });
}

class MeetingRemoteDataSourceImpl implements MeetingRemoteDataSource {
  final ApiService apiService;

  MeetingRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<MeetingModel>> getSentMeetings({int page = 1}) async {
    final response = await apiService.get('/p2p-meeting-requests/sent?page=$page&per_page=20', requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded['data'] as Map<String, dynamic>?;
      if (data != null) {
        final List items = data['items'] ?? [];
        return items.map((json) => MeetingModel.fromJson(json)).toList();
      }
      return [];
    }
    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<List<MeetingModel>> getPendingMeetings({int page = 1, String? status = 'pending'}) async {
    final url = status != null
        ? '/p2p-meeting-requests/inbox?status=$status&page=$page&per_page=20'
        : '/p2p-meeting-requests/inbox?page=$page&per_page=20';
    final response = await apiService.get(url, requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded['data'] as Map<String, dynamic>?;
      if (data != null) {
        final List items = data['items'] ?? [];
        return items.map((json) => MeetingModel.fromJson(json)).toList();
      }
      return [];
    }
    throw Exception(apiService.extractErrorMessage(response));
  }

  @override
  Future<void> acceptMeeting(String id) async {
    final response = await apiService.post('/p2p-meeting-requests/$id/accept', requiresAuth: true);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> rejectMeeting(String id) async {
    final response = await apiService.post('/p2p-meeting-requests/$id/reject', requiresAuth: true);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> rescheduleMeeting(String id, String newScheduledAt, String newPlace, String reason) async {
    final body = {
      'new_scheduled_at': newScheduledAt,
      'new_place': newPlace,
      'reason': reason,
    };
    final response = await apiService.post(
      '/p2p-meeting-requests/$id/reschedule',
      body: body,
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> approveReschedule(String rescheduleRequestId) async {
    final response = await apiService.post(
      '/p2p-meeting-reschedule-requests/$rescheduleRequestId/approve',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> rejectReschedule(String rescheduleRequestId) async {
    final response = await apiService.post(
      '/p2p-meeting-reschedule-requests/$rescheduleRequestId/reject',
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> createMeeting({
    required String requesteeId,
    required String scheduledAt,
    required String place,
    required String message,
  }) async {
    final body = {
      'to_user_id': requesteeId,
      'scheduled_at': scheduledAt,
      'place': place,
      'message': message,
    };
    final response = await apiService.post('/p2p-meeting-requests', body: body, requiresAuth: true);
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
