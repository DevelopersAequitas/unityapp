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
  Future<List<CircleCategoryEntity>> getAvailableCategories(
    String circleId,
  ) async {
    try {
      var userId = await _authStorage.getUserId();

      // If userId is missing (e.g. from an old login), try to fetch it from profile
      if (userId == null) {
        try {
          final profileResponse = await _apiService.get(
            '/profile',
            requiresAuth: true,
          );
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

      if (globalResponse.statusCode == 200 ||
          globalResponse.statusCode == 201) {
        return _parseCategories(globalResponse.body);
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
    }
    return [];
  }

  @override
  Future<List<CircleCategoryEntity>> getSubCategories(int categoryId) async {
    try {
      final response = await _apiService.get(
        '/circle-categories/$categoryId',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        return _parseCategories(response.body);
      }
    } catch (e) {
      debugPrint('Error fetching sub-categories: $e');
    }
    return [];
  }

  List<CircleCategoryEntity> _parseCategories(String responseBody) {
    try {
      final dynamic decoded = jsonDecode(responseBody);
      dynamic categoriesDynamic;
      bool isLevel4 = false;

      if (decoded is Map<String, dynamic>) {
        final dynamic data = decoded['data'] ?? decoded;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('level4_categories')) {
            categoriesDynamic = data['level4_categories'];
            isLevel4 = true;
          } else {
            categoriesDynamic =
                data['available_categories'] ??
                data['categories'] ??
                data['circle_categories'];
          }
        } else if (data is List) {
          categoriesDynamic = data;
        }
      } else if (decoded is List) {
        categoriesDynamic = decoded;
      }

      if (categoriesDynamic is List) {
        return categoriesDynamic
            .whereType<Map<String, dynamic>>()
            .map<CircleCategoryEntity>((e) {
              final model = CircleCategoryModel.fromJson(e);
              if (isLevel4 && model.level == 0) {
                // Force level 4 if we found it in the level4_categories list
                return CircleCategoryModel(
                  id: model.id,
                  name: model.name,
                  slug: model.slug,
                  circleKey: model.circleKey,
                  level: 4,
                  children: model.children,
                );
              }
              return model as CircleCategoryEntity;
            })
            .toList();
      }
    } catch (e) {
      debugPrint('Error parsing categories: $e');
    }
    return [];
  }

  @override
  Future<String?> submitJoinRequest({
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

      final dynamic decoded = jsonDecode(response.body);
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (decoded is Map<String, dynamic>) {
          final isSuccess =
              decoded['success'] == true || decoded['status'] == 'success';
          return isSuccess ? null : (decoded['message'] ?? 'Submission failed');
        }
        return 'Invalid response from server';
      } else {
        if (decoded is Map<String, dynamic>) {
          // Check for specific validation errors as requested by the user
          if (decoded['errors'] != null &&
              decoded['errors'] is Map<String, dynamic>) {
            final errors = decoded['errors'] as Map<String, dynamic>;
            // Take the first error message found in the errors map
            for (var key in errors.keys) {
              final errorList = errors[key];
              if (errorList is List && errorList.isNotEmpty) {
                return errorList.first.toString();
              }
            }
          }
          return decoded['message'] ?? 'Validation failed';
        }
        return 'Server error: ${response.statusCode}';
      }
    } catch (e) {
      return 'An unexpected error occurred: $e';
    }
  }
}
