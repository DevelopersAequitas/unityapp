import 'dart:convert';
import 'package:unity/services/api_service.dart';
import '../models/notification_model.dart';

abstract class NotificationRemoteDataSource {
  Future<List<NotificationModel>> getNotifications();
  Future<void> markAsRead(String id);
  Future<void> clearAll();
}

class NotificationRemoteDataSourceImpl implements NotificationRemoteDataSource {
  final ApiService apiService;
  NotificationRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<NotificationModel>> getNotifications() async {
    final response = await apiService.get('/notifications', requiresAuth: true);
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

      return items.map((e) => NotificationModel.fromJson(e as Map<String, dynamic>)).toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> markAsRead(String id) async {
    final response = await apiService.put('/notifications/$id/mark-as-read', body: {}, requiresAuth: true);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> clearAll() async {
    final response = await apiService.delete('/notifications/clear', requiresAuth: true);
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
