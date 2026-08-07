import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/models/pagination_model.dart';
import '../models/notification_model.dart';

abstract class NotificationRemoteDataSource {
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    int page = 1,
    int limit = 20,
  });
  Future<void> markAsRead(String id);
  Future<void> markAllAsRead();
  Future<void> clearAll();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final ApiService apiService;
  NotificationRemoteDataSourceImpl(this.apiService);

  static const String _clearedIdsKey = 'cleared_notification_ids';

  @override
  Future<PaginatedResponse<NotificationModel>> getNotifications({
    int page = 1,
    int limit = 20,
  }) async {
    final endpoint = '${ApiEndpoints.notifications}?page=$page&limit=$limit';
    final response = await apiService.get(
      endpoint,
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      dynamic data = decoded;
      Map<String, dynamic>? metaJson;

      if (decoded is Map<String, dynamic>) {
        data = decoded['data'] ?? decoded;
        if (decoded['pagination'] is Map<String, dynamic>) {
          metaJson = decoded['pagination'] as Map<String, dynamic>;
        } else if (decoded['meta'] is Map<String, dynamic>) {
          metaJson = decoded['meta'] as Map<String, dynamic>;
        }
      }

      List<dynamic> items = [];
      if (data is Map<String, dynamic>) {
        if (metaJson == null) {
          if (data['pagination'] is Map<String, dynamic>) {
            metaJson = data['pagination'] as Map<String, dynamic>;
          } else if (data['meta'] is Map<String, dynamic>) {
            metaJson = data['meta'] as Map<String, dynamic>;
          }
        }
        if (data['items'] is List) {
          items = data['items'];
        } else if (data['data'] is List) {
          items = data['data'];
        }
      } else if (data is List) {
        items = data;
      }

      final prefs = await SharedPreferences.getInstance();
      final clearedIds = prefs.getStringList(_clearedIdsKey) ?? [];

      final parsedItems = items
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
          .where((item) => !clearedIds.contains(item.id))
          .toList();

      PaginationInfo paginationInfo;
      if (metaJson != null) {
        paginationInfo = PaginationInfo.fromJson(metaJson);
      } else if (data is Map<String, dynamic> &&
          (data.containsKey('current_page') ||
              data.containsKey('last_page') ||
              data.containsKey('total'))) {
        paginationInfo = PaginationInfo.fromJson(data);
      } else if (decoded is Map<String, dynamic> &&
          (decoded.containsKey('current_page') ||
              decoded.containsKey('last_page') ||
              decoded.containsKey('total'))) {
        paginationInfo = PaginationInfo.fromJson(decoded);
      } else {
        final hasNext = items.length >= limit;
        paginationInfo = PaginationInfo(
          currentPage: page,
          perPage: limit,
          total: parsedItems.length,
          lastPage: hasNext ? page + 1 : page,
        );
      }

      return PaginatedResponse<NotificationModel>(
        items: parsedItems,
        pagination: paginationInfo,
        success: true,
      );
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
      final currentRes = await getNotifications(page: 1, limit: 100);
      final currentIds = currentRes.items.map((e) => e.id).where((id) => id.isNotEmpty).toList();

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
