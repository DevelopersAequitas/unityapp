import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/models/event_model.dart';
import '../models/circle_details_model.dart';
import '../../domain/entities/circle_category_status_entity.dart';

abstract class CircleDetailsRemoteDataSource {
  Future<CircleDetailsModel> fetchCircleDetails(String circleId);
  Future<List<CircleMemberModel>> fetchCircleMembers(String circleId);
  Future<List<Map<String, dynamic>>> fetchMyJoinRequests();
  Future<List<EventModel>> fetchCirclePastEvents(String circleId, {int page = 1, int perPage = 10});
  Future<List<ClosedCategoryEntity>> fetchClosedCategories(String circleId);
  Future<List<OpenCategoryNodeEntity>> fetchOpenCategories(String circleId);
}

class CircleDetailsRemoteDataSourceImpl implements CircleDetailsRemoteDataSource {
  final ApiService apiService;
  CircleDetailsRemoteDataSourceImpl(this.apiService);

  @override
  Future<CircleDetailsModel> fetchCircleDetails(String circleId) async {
    final response = await apiService.get('/circles/$circleId', requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      debugPrint('DEBUG: fetchCircleDetails raw body: ${response.body}');
      final decoded = jsonDecode(response.body);
      final data = decoded is Map<String, dynamic> ? (decoded['data'] ?? decoded) : decoded;
      if (data is Map<String, dynamic>) {
        return CircleDetailsModel.fromJson(data);
      }
      throw Exception('Invalid data format for circle details');
    }
    throw Exception('Failed to fetch circle details');
  }

  @override
  Future<List<CircleMemberModel>> fetchCircleMembers(String circleId) async {
    final response = await apiService.get('/circles/$circleId/members', requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      debugPrint('DEBUG: fetchCircleMembers raw body: ${response.body}');
      final decoded = jsonDecode(response.body);
      final data = decoded is Map<String, dynamic> ? (decoded['data'] ?? decoded) : decoded;
      
      final dynamic itemsDynamic = data is Map<String, dynamic> ? (data['items'] ?? data) : data;
      if (itemsDynamic is List) {
        return itemsDynamic
            .whereType<Map<String, dynamic>>()
            .map((e) => CircleMemberModel.fromJson(e))
            .toList();
      }
      return [];
    }
    throw Exception('Failed to fetch circle members');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyJoinRequests() async {
    final response = await apiService.get('/circle-join-requests/my', requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded['data'] ?? decoded;
      return List<Map<String, dynamic>>.from(data['items'] ?? data);
    }
    throw Exception('Failed to fetch join requests');
  }

  @override
  Future<List<EventModel>> fetchCirclePastEvents(String circleId, {int page = 1, int perPage = 10}) async {
    try {
      final response = await apiService.get(
        '/circles/$circleId/past-events?per_page=$perPage&page=$page',
        requiresAuth: true,
      );
      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint('DEBUG: fetchCirclePastEvents raw body: ${response.body}');
        final decoded = jsonDecode(response.body);
        final data = decoded is Map<String, dynamic> ? (decoded['data'] ?? decoded) : decoded;
        final dynamic itemsDynamic = data is Map<String, dynamic> ? (data['items'] ?? data) : data;
        if (itemsDynamic is List) {
          final List<EventModel> list = [];
          for (final item in itemsDynamic) {
            if (item is Map<String, dynamic>) {
              try {
                list.add(EventModel.fromJson(item));
              } catch (e) {
                debugPrint('Error parsing single event item in past events: $e');
              }
            }
          }
          list.sort((a, b) => b.startAt.compareTo(a.startAt));
          return list;
        }
      }
    } catch (e) {
      debugPrint('Error fetching past events for circle $circleId: $e');
    }
    return <EventModel>[];
  }

  @override
  Future<List<ClosedCategoryEntity>> fetchClosedCategories(String circleId) async {
    try {
      final response = await apiService.get(
        '/circles/$circleId/closed-categories',
        requiresAuth: true,
      );
      debugPrint('DEBUG: fetchClosedCategories status: ${response.statusCode}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        List<dynamic> closedList = [];
        if (root is List) {
          closedList = root;
        } else if (root is Map<String, dynamic>) {
          final possible = root['closed_categories'] ??
              root['closedCategories'] ??
              root['categories'] ??
              root['items'] ??
              root['list'] ??
              root['data'];
          if (possible is List) {
            closedList = possible;
          }
        } else if (decoded is List) {
          closedList = decoded;
        }

        return closedList
            .whereType<Map<String, dynamic>>()
            .map((c) => ClosedCategoryEntity.fromJson(c))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching closed categories: $e');
    }
    return [];
  }

  @override
  Future<List<OpenCategoryNodeEntity>> fetchOpenCategories(String circleId) async {
    try {
      final response = await apiService.get(
        '/circles/$circleId/open-categories',
        requiresAuth: true,
      );
      debugPrint('DEBUG: fetchOpenCategories status: ${response.statusCode}');
      if (response.statusCode == 200 || response.statusCode == 201) {
        final decoded = jsonDecode(response.body);
        final dynamic root = decoded is Map<String, dynamic>
            ? (decoded['data'] ?? decoded)
            : decoded;

        List<dynamic> openList = [];
        if (root is List) {
          openList = root;
        } else if (root is Map<String, dynamic>) {
          final possible = root['open_categories'] ??
              root['openCategories'] ??
              root['categories'] ??
              root['items'] ??
              root['tree'] ??
              root['list'] ??
              root['data'];
          if (possible is List) {
            openList = possible;
          }
        } else if (decoded is List) {
          openList = decoded;
        }

        return openList
            .whereType<Map<String, dynamic>>()
            .map((c) => OpenCategoryNodeEntity.fromJson(c))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching open categories: $e');
    }
    return [];
  }
}



