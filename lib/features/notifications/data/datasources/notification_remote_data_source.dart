import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/connection_service.dart';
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

    debugPrint('[NotificationRemoteDataSource] GET $endpoint (${response.statusCode}) Body: ${response.body}');

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      dynamic data = decoded;
      Map<String, dynamic>? metaJson;

      if (decoded is Map) {
        data = decoded['data'] ?? decoded;
        if (decoded['pagination'] is Map) {
          metaJson = Map<String, dynamic>.from(decoded['pagination'] as Map);
        } else if (decoded['meta'] is Map) {
          metaJson = Map<String, dynamic>.from(decoded['meta'] as Map);
        }
      }

      List<dynamic> items = [];
      if (data is Map) {
        if (metaJson == null) {
          if (data['pagination'] is Map) {
            metaJson = Map<String, dynamic>.from(data['pagination'] as Map);
          } else if (data['meta'] is Map) {
            metaJson = Map<String, dynamic>.from(data['meta'] as Map);
          }
        }
        if (data['notifications'] is List) {
          items = data['notifications'] as List;
        } else if (data['items'] is List) {
          items = data['items'] as List;
        } else if (data['data'] is List) {
          items = data['data'] as List;
        } else if (data['list'] is List) {
          items = data['list'] as List;
        } else if (data['rows'] is List) {
          items = data['rows'] as List;
        }
      } else if (data is List) {
        items = data;
      } else if (decoded is Map && decoded['notifications'] is List) {
        items = decoded['notifications'] as List;
      }

      final prefs = await SharedPreferences.getInstance();
      final clearedIds = prefs.getStringList(_clearedIdsKey) ?? [];

      final List<NotificationModel> parsedItems = [];
      for (final raw in items) {
        if (raw is Map) {
          try {
            final model = NotificationModel.fromJson(Map<String, dynamic>.from(raw));
            // Unread or pending notifications must NEVER be suppressed by clearedIds.
            // Only filter out read notifications that were explicitly cleared.
            if (!clearedIds.contains(model.id) || !model.isRead) {
              parsedItems.add(model);
            }
          } catch (e) {
            debugPrint('[NotificationRemoteDataSource] Error parsing notification item: $e');
          }
        }
      }

      // On page 1, fetch pending incoming connection requests from /me/connection-requests
      // so users never miss incoming peer connection requests in the Notification screen.
      if (page == 1) {
        try {
          final connRequests = await ConnectionService().getConnectionRequests();
          final existingIds = parsedItems.map((e) => e.id).toSet();
          final existingRequesterIds = <String>{};
          for (final item in parsedItems) {
            final fromId = item.payload['from_user_id']?.toString() ??
                item.payload['actor_id']?.toString() ??
                item.payload['requester_id']?.toString();
            if (fromId != null && fromId.isNotEmpty) {
              existingRequesterIds.add(fromId);
            }
          }

          for (final req in connRequests) {
            final synthId = 'conn_req_${req.id}';
            if (!existingIds.contains(synthId) &&
                !existingRequesterIds.contains(req.requester.id) &&
                !clearedIds.contains(synthId)) {
              parsedItems.insert(
                0,
                NotificationModel(
                  id: synthId,
                  type: 'connection_request',
                  title: 'New Connection Request',
                  body: '${req.requester.displayName} sent you a connection request.',
                  createdAt: req.createdAt.toIso8601String(),
                  isRead: false,
                  payload: {
                    'type': 'connection_request',
                    'screen': 'incoming_requests',
                    'category': 'connection_request',
                    'request_id': req.id,
                    'requester_id': req.requester.id,
                    'requester_name': req.requester.displayName,
                    'from_user_id': req.requester.id,
                    'user_id': req.requester.id,
                    'member_id': req.requester.id,
                  },
                ),
              );
            }
          }
        } catch (e) {
          debugPrint('[NotificationRemoteDataSource] Note: error checking connection requests: $e');
        }
      }

      PaginationInfo paginationInfo;
      if (metaJson != null) {
        paginationInfo = PaginationInfo.fromJson(metaJson);
      } else if (data is Map &&
          (data.containsKey('current_page') ||
              data.containsKey('last_page') ||
              data.containsKey('total'))) {
        paginationInfo = PaginationInfo.fromJson(Map<String, dynamic>.from(data));
      } else if (decoded is Map &&
          (decoded.containsKey('current_page') ||
              decoded.containsKey('last_page') ||
              decoded.containsKey('total'))) {
        paginationInfo = PaginationInfo.fromJson(Map<String, dynamic>.from(decoded));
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
