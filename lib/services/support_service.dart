import 'dart:convert';

import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';

class SupportService {
  final ApiService _api = ApiService();

  /// Submits a support ticket to backend. Expects a map with keys:
  /// name, email, subject, description
  Future<Map<String, dynamic>> submitTicket(Map<String, dynamic>payload) async {
    final response = await _api.post(ApiEndpoints.support, body: payload, requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      try {
        return jsonDecode(response.body) as Map<String, dynamic>;
      } catch (e) {
        return {'success': true};
      }
    }

    throw Exception(_api.extractErrorMessage(response));
  }

  /// Fetches tickets for the current user.
  Future<List<dynamic>> getTickets() async {
    final response = await _api.get(ApiEndpoints.adminSupportTickets, requiresAuth: true);
    if (response.statusCode == 200) {
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is List) {
          return decoded;
        } else if (decoded is Map && decoded['data'] is List) {
          return decoded['data'] as List<dynamic>;
        }
        return [];
      } catch (e) {
        return [];
      }
    }

    throw Exception(_api.extractErrorMessage(response));
  }
}
