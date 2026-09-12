import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter/foundation.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/models/event_model.dart';
import 'package:unity/models/event_popup_model.dart';
import 'package:unity/services/api_service.dart';

class EventService {
  final ApiService _apiService;

  EventService({ApiService? apiService})
    : _apiService = apiService ?? ApiService();

  /// Fetches events list from `/events/all` (or fallback `/events`) endpoint.
  ///
  /// Returns a Map with keys:
  /// - `success`: boolean
  /// - `message`: status/error message
  /// - `events`: List of parsed [EventModel] objects
  /// - `pagination`: Pagination metadata (page, last_page, per_page, total)
  Future<Map<String, dynamic>> fetchEvents({
    int page = 1,
    int perPage = 20,
    String? circleId,
  }) async {
    try {
      String endpoint = ApiEndpoints.eventsAll;
      final queryParams = <String>[];
      if (circleId != null && circleId.trim().isNotEmpty) {
        queryParams.add('circle_id=${circleId.trim()}');
      }
      if (queryParams.isNotEmpty) {
        endpoint += '?${queryParams.join('&')}';
      }

      var response = await _apiService.get(
        endpoint,
        requiresAuth: true,
      );

      // Fallback to /events if /events/all returns 404
      if (response.statusCode == 404) {
        final fallbackEndpoint = '${ApiEndpoints.events}?page=$page&per_page=$perPage';
        response = await _apiService.get(
          fallbackEndpoint,
          requiresAuth: true,
        );
      }

      // Print pretty-formatted response to Debug Console
      try {
        final prettyJson = const JsonEncoder.withIndent('  ').convert(jsonDecode(response.body));
        developer.log(
          'STATUS: ${response.statusCode}\n$prettyJson',
          name: 'EVENTS_API',
        );
      } catch (_) {
        developer.log('STATUS: ${response.statusCode}\nBODY: ${response.body}', name: 'EVENTS_API');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        if (decoded['success'] == true && decoded['data'] != null) {
          final data = decoded['data'];
          final List<dynamic> rawItems = [];

          if (data is Map<String, dynamic>) {
            // 1. Items array (standard pagination)
            if (data['items'] is List) {
              rawItems.addAll(data['items'] as List);
            }
            // 2. today_events, live_events, upcoming_events (grouped format from /events/all)
            if (data['today_events'] is List) {
              rawItems.addAll(data['today_events'] as List);
            }
            if (data['live_events'] is List) {
              rawItems.addAll(data['live_events'] as List);
            }
            if (data['upcoming_events'] is List) {
              rawItems.addAll(data['upcoming_events'] as List);
            }
          } else if (data is List) {
            rawItems.addAll(data);
          }

          final Set<String> seenIds = {};
          final List<EventModel> events = [];

          for (final item in rawItems) {
            if (item is Map) {
              final mapItem = Map<String, dynamic>.from(item);
              final occId = (mapItem['occurrence_id'] ?? mapItem['id'] ?? mapItem['event_id'] ?? '').toString();
              if (occId.isNotEmpty && seenIds.contains(occId)) {
                continue;
              }
              if (occId.isNotEmpty) {
                seenIds.add(occId);
              }

              try {
                events.add(EventModel.fromJson(mapItem));
              } catch (e, st) {
                debugPrint('[EventService] Error parsing event item: $e\n$st');
              }
            }
          }

          return {
            'success': true,
            'message': decoded['message'] ?? 'Events fetched successfully.',
            'events': events,
            'pagination': (data is Map<String, dynamic> ? data['pagination'] : null) ?? {},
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
    String occurrenceId, {
    String? couponCode,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (couponCode != null && couponCode.trim().isNotEmpty) {
        body['coupon_code'] = couponCode.trim();
      }

      final response = await _apiService.post(
        '/events/$eventId/occurrences/$occurrenceId/register',
        body: body.isNotEmpty ? body : null,
        requiresAuth: true,
      );

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'Event registration successful.'};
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
    String? couponCode,
  }) async {
    try {
      final body = <String, dynamic>{
        'request_reason': requestReason != null && requestReason.trim().isNotEmpty
            ? requestReason.trim()
            : 'I want to attend this event as a cross-circle member.',
      };
      if (couponCode != null && couponCode.trim().isNotEmpty) {
        body['coupon_code'] = couponCode.trim();
      }

      final response = await _apiService.post(
        '/events/$eventId/occurrences/$occurrenceId/registration-request',
        body: body,
        requiresAuth: true,
      );

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'Registration request submitted successfully.'};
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

  /// Registers a normal peer / visitor (user not joined to any circle) for an event
  /// using `POST /public/events/{event_id}/occurrences/{occurrence_id}/register`.
  Future<Map<String, dynamic>> registerPublicVisitorForEvent({
    required String eventId,
    required String occurrenceId,
    required Map<String, dynamic> visitorData,
  }) async {
    try {
      final response = await _apiService.post(
        '/public/events/$eventId/occurrences/$occurrenceId/register',
        body: {
          'visitor_name': visitorData['visitor_name'] ?? '',
          'visitor_email': visitorData['visitor_email'] ?? '',
          'visitor_phone': visitorData['visitor_phone'] ?? '',
          'visitor_company': visitorData['visitor_company'] ?? '',
          'visitor_city': visitorData['visitor_city'] ?? '',
          if (visitorData['coupon_code'] != null &&
              visitorData['coupon_code'].toString().trim().isNotEmpty) ...{
            'coupon_code': visitorData['coupon_code'].toString().trim(),
            'couponCode': visitorData['coupon_code'].toString().trim(),
          },
        },
        requiresAuth: true,
      );

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'Visitor event registration successful.'};
      } else {
        final errorMsg = _apiService.extractErrorMessage(response);
        return {'success': false, 'message': errorMsg};
      }
    } catch (e) {
      debugPrint('EventService registerPublicVisitorForEvent error: $e');
      return {
        'success': false,
        'message': 'Failed to submit visitor event registration. Please try again.',
      };
    }
  }

  /// Registers the user as a visitor/unity peer for an event.
  Future<Map<String, dynamic>> registerAsVisitorUser(
    String eventId,
    String occurrenceId, {
    Map<String, dynamic>? visitorData,
  }) async {
    if (visitorData != null && visitorData.isNotEmpty) {
      return registerPublicVisitorForEvent(
        eventId: eventId,
        occurrenceId: occurrenceId,
        visitorData: visitorData,
      );
    }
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

      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded;
        }
      } catch (_) {}

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {'success': true, 'message': 'Payment status fetched successfully.'};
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

  /// Fetches the current event popup configuration from `/events/all-with-live-status`.
  ///
  /// Returns an [EventPopupModel] if active events are available, prioritizing live ones.
  Future<EventPopupModel?> fetchEventPopup() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.allEventsWithLiveStatus,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        if (decoded['success'] == true && decoded['data'] != null) {
          final data = decoded['data'];
          if (data is List && data.isNotEmpty) {
            // 1. Try to find a live event first
            final liveEvent = data.firstWhere(
              (item) =>
                  item is Map<String, dynamic> &&
                  (item['is_live_event'] == true ||
                      item['event_status']?.toString().toLowerCase() == 'live'),
              orElse: () => null,
            );

            if (liveEvent != null) {
              return EventPopupModel.fromLiveStatusEvent(liveEvent as Map<String, dynamic>);
            }

            // 2. Otherwise, return the first upcoming event in the list
            final firstEvent = data.first;
            if (firstEvent is Map<String, dynamic>) {
              return EventPopupModel.fromLiveStatusEvent(firstEvent);
            }
          }
        }
        debugPrint('[EventService] fetchEventPopup: no active events in response');
        return null;
      } else {
        // Log unexpected status codes with response body for easier debugging.
        debugPrint(
          '[EventService] fetchEventPopup: HTTP ${response.statusCode} - ${response.body}',
        );
        return null;
      }
    } catch (e, stack) {
      debugPrint('[EventService] fetchEventPopup error: $e');
      debugPrintStack(stackTrace: stack);
      return null;
    }
  }

  /// Fetches all active event popup configurations from `/events/all-with-live-status`.
  ///
  /// Returns a list of [EventPopupModel] objects.
  Future<List<EventPopupModel>> fetchEventPopups() async {
    try {
      final response = await _apiService.get(
        ApiEndpoints.allEventsWithLiveStatus,
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> decoded = jsonDecode(response.body);
        if (decoded['success'] == true && decoded['data'] != null) {
          final data = decoded['data'];
          if (data is List) {
            return data
                .whereType<Map<String, dynamic>>()
                .map((item) => EventPopupModel.fromLiveStatusEvent(item))
                .toList();
          }
        }
        return [];
      } else {
        debugPrint(
          '[EventService] fetchEventPopups: HTTP ${response.statusCode} - ${response.body}',
        );
        return [];
      }
    } catch (e, stack) {
      debugPrint('[EventService] fetchEventPopups error: $e');
      debugPrintStack(stackTrace: stack);
      return [];
    }
  }
}
