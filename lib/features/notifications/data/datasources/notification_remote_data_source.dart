import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import '../models/notification_model.dart';

abstract class NotificationRemoteDataSource {
  Future<List<NotificationModel>> getNotifications();
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> clearAll();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final ApiService apiService;
  NotificationRemoteDataSourceImpl(this.apiService);

  static const String _clearedIdsKey = 'cleared_notification_ids';

  @override
  Future<List<NotificationModel>> getNotifications() async {
    final response = await apiService.get(
      ApiEndpoints.notifications,
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      dynamic data = decoded;
      if (decoded is Map<String, dynamic>) {
        data = decoded['data'] ?? decoded;
      }

      List<dynamic> items = [];
      if (data is Map<String, dynamic> && data['items'] is List) {
        items = data['items'];
      } else if (data is List) {
        items = data;
      } else if (data is Map<String, dynamic> && data['data'] is List) {
        items = data['data'];
      }

      final prefs = await SharedPreferences.getInstance();
      final clearedIds = prefs.getStringList(_clearedIdsKey) ?? [];

      return items
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .where((item) => !clearedIds.contains(item.id))
          .toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    final response = await apiService.post(
      ApiEndpoints.markNotificationRead(id),
      body: {},
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> markAllAsRead() async {
    final response = await apiService.post(
      ApiEndpoints.markAllNotificationsRead,
      body: {},
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> clearAll() async {
    // 1. Fetch current notifications to collect all active IDs
    try {
      final currentList = await getNotifications();
      final currentIds = currentList.map((e) => e.id).where((id) => id.isNotEmpty).toList();

      final prefs = await SharedPreferences.getInstance();
      final existingCleared = prefs.getStringList(_clearedIdsKey) ?? [];
      final updatedSet = {...existingCleared, ...currentIds}.toList();
      await prefs.setStringList(_clearedIdsKey, updatedSet);
    } catch (_) {}

    // 2. Call backend clear/mark endpoints
    try {
      final response = await apiService.delete(
        ApiEndpoints.clearNotifications,
        requiresAuth: true,
      );
      if (response.statusCode != 200 && response.statusCode != 204) {
        final postResponse = await apiService.post(
          ApiEndpoints.clearNotifications,
          body: {},
          requiresAuth: true,
        );
        if (postResponse.statusCode != 200 && postResponse.statusCode != 204) {
          await markAllAsRead();
        }
      }
    } catch (_) {
      await markAllAsRead();
    }
  }
}
