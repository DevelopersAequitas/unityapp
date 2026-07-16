import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:unity/features/home/domain/repositories/home_repository.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/circle_service.dart';
import 'package:unity/services/connection_service.dart';
import 'package:unity/services/impact_service.dart';
import 'package:unity/services/p2p_meeting_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';

class HomeRepositoryImpl implements HomeRepository {
  final ApiService _apiService = ApiService();
  final ConnectionService _connectionService = ConnectionService();
  final P2PMeetingService _meetingService = P2PMeetingService();
  final ChatService _chatService = ChatService();
  final CircleService _circleService = CircleService();
  final ImpactService _impactService = ImpactService();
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

        List<Map<String, dynamic>> items = const [];
        if (data is Map<String, dynamic> && data['items'] is List) {
          items = (data['items'] as List).whereType<Map<String, dynamic>>().toList();
        } else if (data is List) {
          items = data.whereType<Map<String, dynamic>>().toList();
        }

        int unreadCount = 0;
        for (var item in items) {
          final bool isRead = item['is_read'] == true || item['read_at'] != null;
          if (!isRead) {
            unreadCount++;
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

  (int total, bool hadExplicitTotal) _parseTotalLifeImpactedFromHistory(dynamic decoded) {
    final fromKey = _deepReadTotalLifeImpacted(decoded);
    if (fromKey != null) return (fromKey, true);
    final sum = _sumImpactValuesUnderItemsTrees(decoded);
    return (sum, false);
  }

  int? _deepReadTotalLifeImpacted(dynamic decoded) {
    int? walk(dynamic node) {
      final m = _jsonObjectToStringKeyMap(node);
      if (m == null) return null;
      if (m.containsKey('total_life_impacted')) {
        final n = _readIntLoose(m['total_life_impacted']);
        if (n != null) return n;
      }
      for (final v in m.values) {
        if (v is Map) {
          final n = walk(v);
          if (n != null) return n;
        } else if (v is List) {
          for (final e in v) {
            final n = walk(e);
            if (n != null) return n;
          }
        }
      }
      return null;
    }
    return walk(decoded);
  }

  int _sumImpactValuesUnderItemsTrees(dynamic decoded) {
    var sum = 0;
    void walk(dynamic node) {
      final m = _jsonObjectToStringKeyMap(node);
      if (m != null) {
        if (m.containsKey('impact_value')) {
          sum += _readIntLoose(m['impact_value']) ?? 0;
        }
        for (final v in m.values) {
          if (v is Map || v is List) walk(v);
        }
      } else if (node is List) {
        for (final e in node) {
          walk(e);
        }
      }
    }
    walk(decoded);
    return sum;
  }

  Map<String, dynamic>? _jsonObjectToStringKeyMap(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) {
      return value.map((dynamic k, dynamic v) => MapEntry(k.toString(), v));
    }
    return null;
  }

  int? _readIntLoose(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toInt();
    return int.tryParse(v.toString());
  }
}
