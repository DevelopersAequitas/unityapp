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
  Future<Map<String, dynamic>> fetchEvents({
    int page = 1,
    int perPage = 20,
  }) async {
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
        'message':
            'Failed to fetch events. Please check your network and try again.',
        'events': <EventModel>[],
        'pagination': {},
      };
    }
  }

  /// Registers/RSVPs the user for an event using `/events/{event_id}/occurrences/{occurrence_id}/register`.
  ///
  /// Returns a Map of the API response JSON.
  Future<Map<String, dynamic>> registerForEvent(
    String eventId,
    String occurrenceId,
  ) async {
    try {
      final response = await _apiService.post(
        '/events/$eventId/occurrences/$occurrenceId/register',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {'success': false, 'message': errorMsg};
      }
    } catch (e) {
      debugPrint('EventService registerForEvent error: $e');
      return {
        'success': false,
        'message': 'Failed to submit event registration. Please try again.',
      };
    }
  }

  /// Submits a registration request for an event using `/events/{event_id}/occurrences/{occurrence_id}/registration-request`.
  Future<Map<String, dynamic>> requestRegistrationForEvent(
    String eventId,
    String occurrenceId, {
    String? requestReason,
  }) async {
    try {
      final response = await _apiService.post(
        '/events/$eventId/occurrences/$occurrenceId/registration-request',
        body: {
          'request_reason': requestReason != null && requestReason.trim().isNotEmpty
              ? requestReason.trim()
              : 'I want to attend this event as a cross-circle member.',
        },
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {'success': false, 'message': errorMsg};
      }
    } catch (e) {
      debugPrint('EventService requestRegistrationForEvent error: $e');
      return {
        'success': false,
        'message': 'Failed to submit registration request. Please try again.',
      };
    }
  }

  /// Registers the user as a visitor/unity peer for an event.
  /// Standardized to call the proper register endpoint: `/events/{event_id}/occurrences/{occurrence_id}/register`.
  Future<Map<String, dynamic>> registerAsVisitorUser(
    String eventId,
    String occurrenceId,
  ) async {
    return registerForEvent(eventId, occurrenceId);
  }

  /// Fetches the user's registrations from `/events/my-registrations`.
  Future<Map<String, dynamic>> fetchMyRegistrations() async {
    try {
      final response = await _apiService.get(
        '/events/my-registrations',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body) as Map<String, dynamic>;
        return decoded;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {'success': false, 'message': errorMsg};
      }
    } catch (e) {
      debugPrint('EventService fetchMyRegistrations error: $e');
      return {
        'success': false,
        'message': 'Failed to load registrations. Please try again.',
      };
    }
  }

  /// Fetches the user's registration requests from `/events/registration-requests/my`.
  Future<Map<String, dynamic>> fetchMyRegistrationRequests() async {
    try {
      final response = await _apiService.get(
        '/events/registration-requests/my',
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
      debugPrint('EventService fetchMyRegistrationRequests error: $e');
      return {
        'success': false,
        'message': 'Failed to load registration requests. Please try again.',
      };
    }
  }

  /// Checks the payment status of an event registration request by registration ID.
  Future<Map<String, dynamic>> checkPaymentStatus(String registrationId) async {
    try {
      final response = await _apiService.get(
        '/events/registrations/$registrationId/payment-status',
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
      debugPrint('EventService checkPaymentStatus error: $e');
      return {
        'success': false,
        'message': 'Failed to check payment status. Please try again.',
      };
    }
  }

  /// Fetches all events (live, today, upcoming) for a specific circle.
  ///
  /// GET `/events/all?circle_id={circle_id}`
  Future<Map<String, dynamic>> fetchCircleEvents(String circleId) async {
    try {
      final response = await _apiService.get(
        '/events/all?circle_id=$circleId',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        return decoded;
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {'success': false, 'message': errorMsg};
      }
    } catch (e) {
      debugPrint('EventService fetchCircleEvents error: $e');
      return {
        'success': false,
        'message': 'Failed to fetch circle events: $e',
      };
    }
  }
}
