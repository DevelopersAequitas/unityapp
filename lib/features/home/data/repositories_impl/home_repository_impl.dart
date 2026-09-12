import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/features/home/domain/repositories/home_repository.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';

class HomeRepositoryImpl implements HomeRepository {
  final ApiService _apiService = ApiService();
  final ConnectionService _connectionService = ConnectionService();
  final P2PMeetingService _meetingService = P2PMeetingService();
  final ChatService _chatService = ChatService();
  final CircleService _circleService = CircleService();
  final ProfileService _profileService = ProfileService();

  @override
  Future<Map<String, dynamic>> getProfile() async {
    return await _profileService.getProfile();
  }

  @override
  Future<int> getConnectionRequestsCount() async {
    try {
      final requests = await _connectionService.getConnectionRequests();
      return requests.length;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<int> getPendingMeetingCount() async {
    try {
      return await _meetingService.getPendingMeetingCount();
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<int> getChatUnreadCount() async {
    try {
      int totalUnreadMessages = 0;
      final results = await Future.wait([
        _chatService.getChats(),
        _circleService.fetchMyCircles(),
      ]);

      final chats = results[0] as List<dynamic>;
      final circles = results[1] as List<dynamic>;

      for (final chat in chats) {
        final int count = (chat.unreadCount as num?)?.toInt() ?? 0;
        if (count > 0) {
          totalUnreadMessages += count;
        }
      }
      for (final circle in circles) {
        final int count = (circle.unreadCount as num?)?.toInt() ?? 0;
        if (count > 0) {
          totalUnreadMessages += count;
        }
      }
      return totalUnreadMessages < 0 ? 0 : totalUnreadMessages;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<int> getUnreadNotificationsCount() async {
    try {
      final response = await _apiService.get(ApiEndpoints.notifications, requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        dynamic data = decoded;
        if (decoded is Map<String, dynamic>) {
          data = decoded['data'] ?? decoded;
        }

        List<dynamic> items = const [];
        if (data is Map<String, dynamic>) {
          if (data['items'] is List) {
            items = data['items'] as List;
          } else if (data['notifications'] is List) {
            items = data['notifications'] as List;
          } else if (data['data'] is List) {
            items = data['data'] as List;
          } else if (data['list'] is List) {
            items = data['list'] as List;
          }
        } else if (data is List) {
          items = data;
        } else if (decoded is Map<String, dynamic> && decoded['notifications'] is List) {
          items = decoded['notifications'] as List;
        }

        int unreadCount = 0;
        for (var raw in items) {
          if (raw is Map) {
            final item = Map<String, dynamic>.from(raw);
            final bool isRead = item['is_read'] == true ||
                item['read_at'] != null ||
                item['isRead'] == true ||
                item['readAt'] != null;
            if (!isRead) {
              unreadCount++;
            }
          }
        }
        return unreadCount;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<int> getTotalImpactCount() async {
    try {
      final response = await _apiService.get(ApiEndpoints.impactHistory, requiresAuth: true);
      if (response.statusCode != 200 && response.statusCode != 201) return 0;
      
      final data = jsonDecode(response.body);
      
      int? deepSearch(Map m) {
        for (var key in m.keys) {
          if (key.toString().toLowerCase().contains('impact')) {
             if (m[key] is int) return m[key];
             if (int.tryParse(m[key]?.toString() ?? '') != null) return int.parse(m[key].toString());
          }
        }
        for (var val in m.values) {
          if (val is Map) {
             var res = deepSearch(val);
             if (res != null) return res;
          }
        }
        return null;
      }

      int count = 0;
      if (data is Map) {
         count = deepSearch(data) ?? 0;
         if (count > 0) return count;
         
         if (data['data'] is List) {
            return (data['data'] as List).length;
         }
      } else if (data is List) {
         return data.length;
      }
      return 0;
    } catch (e) {
      debugPrint('Error fetching impact count: $e');
      return 0;
    }
  }
}
