import 'dart:convert';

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

      return items
          .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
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
    final notifications = await getNotifications();
    for (final n in notifications) {
      if (!n.isRead) {
        await markAsRead(n.id);
      }
    }
  }

  @override
  Future<void> clearAll() async {
    final response = await apiService.delete(
      ApiEndpoints.clearNotifications,
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
