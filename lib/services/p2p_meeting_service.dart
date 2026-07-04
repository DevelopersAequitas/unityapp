import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/models/p2p_meeting_model.dart';
import 'package:unity/services/api_service.dart';

class P2PMeetingService {
  final ApiService _apiService = ApiService();

  /// Create a new P2P meeting request
  Future<P2PMeetingRequest?> createMeetingRequest({
    required String inviteeId,
    required DateTime scheduledAt,
    required String place,
    required String message,
  }) async {
    try {
      final response = await _apiService.post(
        '/p2p-meeting-requests',
        body: {
          'to_user_id': inviteeId,
          'scheduled_at': scheduledAt.toUtc().toIso8601String(),
          'place': place,
          'message': message,
        },
        requiresAuth: true,
      );

      debugPrint('Create meeting response status: ${response.statusCode}');
      debugPrint('Create meeting response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        try {
          final decoded = jsonDecode(response.body);
          debugPrint('Decoded response: $decoded');

          // Try different response structures
          var data = decoded['data'] as Map<String, dynamic>?;

          // If data is null, try using the decoded response directly
          if (data == null && decoded is Map<String, dynamic>) {
            data = decoded;
          }

          if (data != null) {
            return P2PMeetingRequest.fromJson(data);
          }
        } catch (parseError) {
          debugPrint('Error parsing response: $parseError');
        }
      } else {
        debugPrint('API error: ${response.statusCode} - ${response.body}');
      }
      return null;
    } catch (e) {
      debugPrint('Error creating meeting request: $e');
      return null;
    }
  }

  /// Get pending meeting requests (inbox) with pagination support
  /// [page] - Page number (default: 1)
  /// [perPage] - Items per page (default: 20)
  Future<List<P2PMeetingRequest>?> getPendingMeetingRequests({
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _apiService.get(
        '/p2p-meeting-requests/inbox?status=pending&page=$page&per_page=$perPage',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          final items = data['items'] as List?;
          if (items != null) {
            return items
                .whereType<Map<String, dynamic>>()
                .map((item) => P2PMeetingRequest.fromJson(item))
                .toList();
          }
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching pending meeting requests: $e');
      return null;
    }
  }

  /// Get sent meeting requests with pagination support
  /// [page] - Page number (default: 1)
  /// [perPage] - Items per page (default: 20)
  Future<List<P2PMeetingRequest>?> getSentMeetingRequests({
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _apiService.get(
        '/p2p-meeting-requests/sent?page=$page&per_page=$perPage',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          final items = data['items'] as List?;
          if (items != null) {
            return items
                .whereType<Map<String, dynamic>>()
                .map((item) => P2PMeetingRequest.fromJson(item))
                .toList();
          }
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error fetching sent meeting requests: $e');
      return null;
    }
  }

  /// Accept a meeting request
  Future<P2PMeetingRequest?> acceptMeetingRequest(
    String meetingRequestId,
  ) async {
    try {
      final response = await _apiService.post(
        '/p2p-meeting-requests/$meetingRequestId/accept',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          return P2PMeetingRequest.fromJson(data);
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error accepting meeting request: $e');
      return null;
    }
  }

  /// Reject a meeting request
  Future<P2PMeetingRequest?> rejectMeetingRequest(
    String meetingRequestId,
  ) async {
    try {
      final response = await _apiService.post(
        '/p2p-meeting-requests/$meetingRequestId/reject',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final data = decoded['data'] as Map<String, dynamic>?;
        if (data != null) {
          return P2PMeetingRequest.fromJson(data);
        }
      }
      return null;
    } catch (e) {
      debugPrint('Error rejecting meeting request: $e');
      return null;
    }
  }

  /// Get count of pending meeting requests
  Future<int> getPendingMeetingCount() async {
    try {
      final pending = await getPendingMeetingRequests();
      return pending?.length ?? 0;
    } catch (e) {
      debugPrint('Error fetching pending meeting count: $e');
      return 0;
    }
  }

  /// Get all scheduled meetings (combine both sent and received)
  Future<
    ({List<P2PMeetingRequest> scheduled, List<P2PMeetingRequest> history})?
  >
  getAllMeetings() async {
    try {
      final sentRequests = await getSentMeetingRequests();
      final inboxRequests = await getPendingMeetingRequests();

      final allRequests = [...?sentRequests, ...?inboxRequests];

      final scheduled = allRequests
          .where((req) => req.status == 'pending' || req.status == 'accepted')
          .toList();

      final history = allRequests
          .where((req) => req.status == 'rejected' || req.respondedAt != null)
          .toList();

      return (scheduled: scheduled, history: history);
    } catch (e) {
      debugPrint('Error fetching all meetings: $e');
      return null;
    }
  }
}
