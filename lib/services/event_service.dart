import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/services/api_service.dart';

class EventService {
  final ApiService _apiService;

  EventService({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  /// Fetches paginated events list from `/events` endpoint.
  /// 
  /// Returns a Map with keys:
  /// - `success`: boolean
  /// - `message`: status/error message
  /// - `events`: List of parsed [EventModel] objects
  /// - `pagination`: Pagination metadata (page, last_page, per_page, total)
  Future<Map<String, dynamic>> fetchEvents({int page = 1, int perPage = 20}) async {
    try {
      final response = await _apiService.get(
        '${ApiEndpoints.events}?page=$page&per_page=$perPage',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        if (decoded['success'] == true && decoded['data'] != null) {
          final data = decoded['data'] as Map<String, dynamic>;
          final itemsList = data['items'] as List<dynamic>? ?? [];
          final events = itemsList
              .whereType<Map<String, dynamic>>()
              .map((item) => EventModel.fromJson(item))
              .toList();

          return {
            'success': true,
            'message': decoded['message'] ?? 'Events fetched successfully.',
            'events': events,
            'pagination': data['pagination'] ?? {},
          };
        } else {
          return {
            'success': false,
            'message': decoded['message'] ?? 'Failed to parse events data',
            'events': <EventModel>[],
            'pagination': {},
          };
        }
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {
          'success': false,
          'message': errorMsg,
          'events': <EventModel>[],
          'pagination': {},
        };
      }
    } catch (e) {
      debugPrint('EventService fetchEvents error: $e');
      return {
        'success': false,
        'message': 'Failed to fetch events. Please check your network and try again.',
        'events': <EventModel>[],
        'pagination': {},
      };
    }
  }

  /// Registers/RSVPs the user for an event using `/events/{occurrence_id}/register`.
  /// 
  /// Returns a Map of the API response JSON.
  Future<Map<String, dynamic>> registerForEvent(String occurrenceId) async {
    try {
      final response = await _apiService.post(
        ApiEndpoints.registerEvent(occurrenceId),
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {
          'success': false,
          'message': errorMsg,
        };
      }
    } catch (e) {
      debugPrint('EventService registerForEvent error: $e');
      return {
        'success': false,
        'message': 'Failed to submit event registration. Please try again.',
      };
    }
  }

  /// Registers the user as a visitor/unity peer for an event using `/events/{event_id}/occurrences/{occurrence_id}/visitor-register-as-user`.
  Future<Map<String, dynamic>> registerAsVisitorUser(String eventId, String occurrenceId) async {
    try {
      final response = await _apiService.post(
        '/events/$eventId/occurrences/$occurrenceId/visitor-register-as-user',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {
          'success': false,
          'message': errorMsg,
        };
      }
    } catch (e) {
      debugPrint('EventService registerAsVisitorUser error: $e');
      return {
        'success': false,
        'message': 'Failed to submit visitor registration. Please try again.',
      };
    }
  }
}
