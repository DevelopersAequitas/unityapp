import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/settings/data/models/notification_preferences_model.dart';
import 'package:unity/services/api_service.dart';

abstract class SettingsRemoteDataSource {
  Future<NotificationPreferencesModel> getNotificationPreferences();
  Future<NotificationPreferencesModel> updateNotificationPreferences(
    Map<String, dynamic> body,
  );
}

class SettingsRemoteDataSourceImpl implements SettingsRemoteDataSource {
  final ApiService _apiService;

  SettingsRemoteDataSourceImpl({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  @override
  Future<NotificationPreferencesModel> getNotificationPreferences() async {
    try {
      debugPrint('[NotificationPreferences] 🚀 GET ${ApiEndpoints.notificationPreferences}');
      final response = await _apiService.get(
        ApiEndpoints.notificationPreferences,
        requiresAuth: true,
      );
      debugPrint('[NotificationPreferences] 📥 GET Status: ${response.statusCode} | Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        final dynamic data = json['data'];
        if (data is Map<String, dynamic>) {
          return NotificationPreferencesModel.fromJson(data);
        } else if (data is Map) {
          return NotificationPreferencesModel.fromJson(
            Map<String, dynamic>.from(data),
          );
        }
      }
      return const NotificationPreferencesModel();
    } catch (e) {
      debugPrint('[NotificationPreferences] ❌ GET Error: $e');
      return const NotificationPreferencesModel();
    }
  }

  @override
  Future<NotificationPreferencesModel> updateNotificationPreferences(
    Map<String, dynamic> body,
  ) async {
    try {
      debugPrint('[NotificationPreferences] 🚀 UPDATE body: ${jsonEncode(body)}');
      http.Response response = await _apiService.put(
        ApiEndpoints.notificationPreferences,
        body: body,
        requiresAuth: true,
      );
      debugPrint('[NotificationPreferences] 📥 PUT Status: ${response.statusCode} | Body: ${response.body}');

      if (response.statusCode == 405 || response.statusCode == 404) {
        debugPrint('[NotificationPreferences] 🔄 Retrying with PATCH...');
        response = await _apiService.patch(
          ApiEndpoints.notificationPreferences,
          body: body,
          requiresAuth: true,
        );
        debugPrint('[NotificationPreferences] 📥 PATCH Status: ${response.statusCode} | Body: ${response.body}');
      }

      if (response.statusCode == 405) {
        debugPrint('[NotificationPreferences] 🔄 Retrying with POST...');
        response = await _apiService.post(
          ApiEndpoints.notificationPreferences,
          body: body,
          requiresAuth: true,
        );
        debugPrint('[NotificationPreferences] 📥 POST Status: ${response.statusCode} | Body: ${response.body}');
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final Map<String, dynamic> json = jsonDecode(response.body);
        final dynamic data = json['data'];
        if (data is Map) {
          return NotificationPreferencesModel.fromJson(
            Map<String, dynamic>.from(data),
          );
        }
        return NotificationPreferencesModel.fromJson(body);
      } else {
        String errorMsg = 'Failed to update preferences (${response.statusCode})';
        try {
          final Map<String, dynamic> json = jsonDecode(response.body);
          if (json['message'] != null) {
            errorMsg = json['message'].toString();
          }
        } catch (_) {}
        debugPrint('[NotificationPreferences] ⚠️ Update failed: $errorMsg');
        throw Exception(errorMsg);
      }
    } catch (e) {
      debugPrint('[NotificationPreferences] ❌ Update Error: $e');
      rethrow;
    }
  }
}
