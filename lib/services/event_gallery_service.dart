import 'dart:convert';
import 'package:unity/services/api_service.dart';

/// EventGalleryService - Handles event gallery-related API calls
///
/// Endpoints:
/// - GET /event-galleries                     → list of gallery events
/// - GET /event-galleries/{eventId}           → single event with media[]
class EventGalleryService {
  final ApiService _apiService = ApiService();

  bool _isHtmlResponse(String body) {
    if (body.isEmpty) return false;
    final trimmed = body.trim();
    return trimmed.startsWith('<!DOCTYPE') ||
        trimmed.startsWith('<!doctype') ||
        trimmed.startsWith('<html') ||
        trimmed.startsWith('<HTML');
  }

  /// Fetches paginated list of event galleries.
  ///
  /// Returns:
  /// {
  ///   'success': bool,
  ///   'message': String,
  ///   'data': {
  ///     'items': List<dynamic>,
  ///     'pagination': Map<String, dynamic>
  ///   }
  /// }
  Future<Map<String, dynamic>> fetchEventGalleries({int page = 1}) async {
    try {
      final response = await _apiService.get(
        '/event-galleries?page=$page',
        requiresAuth: true,
      );

      if (_isHtmlResponse(response.body) ||
          response.statusCode == 401 ||
          response.statusCode == 403) {
        return {
          'success': false,
          'message': 'Please login again to continue',
        };
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {
            'success': false,
            'message': 'Response body is empty',
          };
        }

        final data = jsonDecode(responseBody);

        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items = responseData?['items'] as List<dynamic>? ?? [];
        final pagination =
            responseData?['pagination'] as Map<String, dynamic>? ?? {};

        return {
          'success': true,
          'data': {
            'items': items,
            'pagination': pagination,
          },
          'message': 'Event galleries fetched successfully',
        };
      } else {
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message': errorData['message'] ??
                errorData['error'] ??
                _apiService.extractErrorMessage(response),
          };
        } catch (_) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {
          'success': false,
          'message': 'Please login again to continue',
        };
      }

      return {
        'success': false,
        'message': 'Error fetching event galleries: ${e.toString()}',
      };
    }
  }

  /// Fetches a single event gallery with its media list.
  ///
  /// Returns:
  /// {
  ///   'success': bool,
  ///   'message': String,
  ///   'data': Map<String, dynamic> (event object with media[])
  /// }
  Future<Map<String, dynamic>> fetchEventGalleryDetail(String eventId) async {
    try {   
      final response = await _apiService.get(
        '/event-galleries/$eventId',
        requiresAuth: true,
      );

      if (_isHtmlResponse(response.body) ||
          response.statusCode == 401 ||
          response.statusCode == 403) {
        return {
          'success': false,
          'message': 'Please login again to continue',
        };
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {
            'success': false,
            'message': 'Response body is empty',
          };
        }

        final data = jsonDecode(responseBody);

        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        if (responseData == null) {
          return {
            'success': false,
            'message': 'Invalid response format from server',
          };
        }

        return {
          'success': true,
          'data': responseData,
          'message': 'Event gallery fetched successfully',
        };
      } else {
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message': errorData['message'] ??
                errorData['error'] ??
                _apiService.extractErrorMessage(response),
          };
        } catch (_) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {
          'success': false,
          'message': 'Please login again to continue',
        };
      }

      return {
        'success': false,
        'message': 'Error fetching event gallery: ${e.toString()}',
      };
    }
  }
}


