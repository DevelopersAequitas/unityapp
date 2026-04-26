import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/features/circle_join/domain/entities/circle_category.dart';
import 'package:unity/features/circle_join/domain/repositories/circle_join_repository.dart';
import 'package:unity/features/circle_join/data/models/circle_category_model.dart';

class CircleJoinRepositoryImpl implements CircleJoinRepository {
  final ApiService _apiService;
  final AuthStorage _authStorage = AuthStorage();

  CircleJoinRepositoryImpl(this._apiService);

  @override
  Future<List<CircleCategoryEntity>> getAvailableCategories(String circleId) async {
    try {
      var userId = await _authStorage.getUserId();
      
      // If userId is missing (e.g. from an old login), try to fetch it from profile
      if (userId == null) {
        try {
          final profileResponse = await _apiService.get('/profile', requiresAuth: true);
          if (profileResponse.statusCode == 200) {
            final profileData = jsonDecode(profileResponse.body);
            final data = profileData['data'] ?? profileData;
            final user = data['user'] ?? data;
            if (user != null && user['id'] != null) {
              userId = user['id'].toString();
              await _authStorage.saveUserId(userId);
            }
          }
        } catch (e) {
          debugPrint('Error fetching profile for userId: $e');
        }
      }

      // 1. Try the circle-specific available categories (Requires userId)
      if (userId != null) {
        final response = await _apiService.get(
          '/members/$userId/available-categories?circle_id=$circleId',
          requiresAuth: true,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final categories = _parseCategories(response.body);
          if (categories.isNotEmpty) return categories;
        }
      }

      // 2. Fallback: try the global categories endpoint
      final globalResponse = await _apiService.get(
        '/circle-categories',
        requiresAuth: true,
      );

      if (globalResponse.statusCode == 200 || globalResponse.statusCode == 201) {
        return _parseCategories(globalResponse.body);
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
    return [];
  }

  List<CircleCategoryEntity> _parseCategories(String responseBody) {
    try {
      final dynamic decoded = jsonDecode(responseBody);
      dynamic categoriesDynamic;

      if (decoded is Map<String, dynamic>) {
        final dynamic data = decoded['data'] ?? decoded;
        if (data is Map<String, dynamic>) {
          categoriesDynamic = data['available_categories'] ?? data['categories'] ?? data['circle_categories'];
        } else if (data is List) {
          categoriesDynamic = data;
        }
      } else if (decoded is List) {
        categoriesDynamic = decoded;
      }

      if (categoriesDynamic is List) {
        return categoriesDynamic
            .whereType<Map<String, dynamic>>()
            .map<CircleCategoryEntity>((e) => CircleCategoryModel.fromJson(e) as CircleCategoryEntity)
            .toList();
      }
    } catch (e) {
      debugPrint('Error parsing categories: $e');
    }
    return [];
  }

  @override
  Future<bool> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    int? level4CategoryId,
  }) async {
    try {
      final body = <String, dynamic>{
        'circle_id': circleId,
        'reason_for_joining': reasonForJoining,
      };

      if (level4CategoryId != null) {
        body['level4_category_id'] = level4CategoryId;
      }

      final response = await _apiService.post(
        '/circle-join-requests',
        requiresAuth: true,
        body: body,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final dynamic decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic>) {
          return decoded['success'] == true || decoded['status'] == 'success';
        }
        return false;
      }
    } catch (_) {}
    return false;
  }
}
