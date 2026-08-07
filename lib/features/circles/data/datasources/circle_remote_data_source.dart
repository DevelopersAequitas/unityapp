import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/models/notification_payload_models.dart';
import '../models/circle_model.dart';

abstract class CircleRemoteDataSource {
  Future<List<CircleModel>> getMyCircles();
  Future<List<CircleJoinRequestModel>> getMyJoinRequests();
  Future<List<CircleModel>> getAllCircles();
  Future<String?> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    dynamic level4CategoryId,
    bool isOtherCategory = false,
    String? otherCategoryName,
  });
  Future<List<Map<String, dynamic>>> getAvailableCategories(String circleId);
  Future<List<Map<String, dynamic>>> getSubCategories(int categoryId);
  Future<List<Map<String, dynamic>>> getCircleMembers(String circleId);
  Future<List<CircleCategoryModel>> getCategories();
}

class CircleRemoteDataSourceImpl implements CircleRemoteDataSource {
  final ApiService apiService;

  CircleRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<CircleModel>> getMyCircles() async {
    final response = await apiService.get(
      ApiEndpoints.myCircles,
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic root = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded['items'] ?? decoded)
          : decoded;

      List<dynamic> items = [];
      if (root is List) {
        items = root;
      } else if (root is Map<String, dynamic>) {
        final possibleList =
            root['items'] ?? root['data'] ?? root['circles'] ?? root['list'];
        if (possibleList is List) {
          items = possibleList;
        } else {
          for (final value in root.values) {
            if (value is List) {
              items = value;
              break;
            }
          }
        }
      }

      return items.whereType<Map<String, dynamic>>().map((json) {
        final Map<String, dynamic> circleJson =
            (json.containsKey('circle') &&
                json['circle'] is Map<String, dynamic>)
            ? Map<String, dynamic>.from(json['circle'] as Map<String, dynamic>)
            : Map<String, dynamic>.from(json);
        circleJson['is_member'] = true;
        circleJson['member_status'] = 'approved';
        if (json.containsKey('role')) {
          circleJson['role'] = json['role'];
        }
        if (json.containsKey('member_status')) {
          circleJson['member_status'] = json['member_status'];
        }
        if (json.containsKey('status')) {
          circleJson['member_status'] ??= json['status'];
        }
        // Since this comes from getMyCircles, the user is inherently a member
        circleJson['is_member'] = true;
        return CircleModel.fromJson(circleJson);
      }).toList();
    } else {
      throw Exception('Failed to load my circles');
    }
  }

  @override
  Future<List<CircleJoinRequestModel>> getMyJoinRequests() async {
    final response = await apiService.get(
      '/circle-join-requests/my',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic data = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded)
          : decoded;
      final dynamic itemsDynamic = data is Map<String, dynamic>
          ? data['items']
          : data;
      final List<dynamic> items =
          (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

      return items
          .whereType<Map<String, dynamic>>()
          .map((json) => CircleJoinRequestModel.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to load join requests');
    }
  }

  @override
  Future<List<CircleModel>> getAllCircles() async {
    final response = await apiService.get(
      '/circles?page=1&per_page=100',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic root = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded)
          : decoded;
      final dynamic itemsDynamic = root is Map<String, dynamic>
          ? root['items']
          : root;
      final List<dynamic> items =
          (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

      return items
          .whereType<Map<String, dynamic>>()
          .map((json) => CircleModel.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to load all circles');
    }
  }

  @override
  Future<String?> submitJoinRequest({
    required String circleId,
    required String reasonForJoining,
    dynamic level4CategoryId,
    bool isOtherCategory = false,
    String? otherCategoryName,
  }) async {
    final body = <String, dynamic>{
      'circle_id': circleId,
      'reason_for_joining': reasonForJoining,
    };

    if (isOtherCategory) {
      body['category_id'] = 1;
      body['level4_category_id'] = 'other';
      body['is_other_category'] = true;
      if (otherCategoryName != null && otherCategoryName.trim().isNotEmpty) {
        body['other_category_name'] = otherCategoryName.trim();
        body['custom_category_name'] = otherCategoryName.trim();
      }
    } else if (level4CategoryId != null) {
      body['category_id'] = level4CategoryId;
      body['level4_category_id'] = level4CategoryId;
    }

    final response = await apiService.post(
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
        if (decoded['errors'] != null &&
            decoded['errors'] is Map<String, dynamic>) {
          final errors = decoded['errors'] as Map<String, dynamic>;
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
  }

  @override
  Future<List<Map<String, dynamic>>> getAvailableCategories(
    String circleId,
  ) async {
    final response = await apiService.get(
      '/circle-categories?circle_id=$circleId',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic data = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded)
          : decoded;

      dynamic categoriesDynamic;
      if (data is Map<String, dynamic>) {
        categoriesDynamic =
            data['available_categories'] ??
            data['categories'] ??
            data['circle_categories'] ??
            data['level4_categories'];
      } else if (data is List) {
        categoriesDynamic = data;
      }

      if (categoriesDynamic is List) {
        return categoriesDynamic.whereType<Map<String, dynamic>>().toList();
      }
    }
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> getSubCategories(int categoryId) async {
    final response = await apiService.get(
      '/circle-categories/$categoryId',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic data = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded)
          : decoded;

      if (data is List) {
        return data.whereType<Map<String, dynamic>>().toList();
      } else if (data is Map<String, dynamic>) {
        final possibleList =
            data['children'] ?? data['items'] ?? data['level4_categories'];
        if (possibleList is List) {
          return possibleList.whereType<Map<String, dynamic>>().toList();
        }
      }
    }
    return [];
  }

  @override
  Future<List<Map<String, dynamic>>> getCircleMembers(String circleId) async {
    final response = await apiService.get(
      '/circles/$circleId/members',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic data = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded)
          : decoded;

      if (data is List) {
        return data.whereType<Map<String, dynamic>>().toList();
      } else if (data is Map<String, dynamic>) {
        final possibleList = data['members'] ?? data['items'] ?? data['data'];
        if (possibleList is List) {
          return possibleList.whereType<Map<String, dynamic>>().toList();
        }
      }
    }
    return [];
  }

  @override
  Future<List<CircleCategoryModel>> getCategories() async {
    final response = await apiService.get(
      ApiEndpoints.circleCategories,
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final dynamic decoded = jsonDecode(response.body);
      final dynamic root = decoded is Map<String, dynamic>
          ? (decoded['data'] ?? decoded)
          : decoded;
      final dynamic itemsDynamic = root is Map<String, dynamic>
          ? (root['items'] ?? root['categories'])
          : root;
      final List<dynamic> items =
          (itemsDynamic as List<dynamic>?) ?? const <dynamic>[];

      return items
          .whereType<Map<String, dynamic>>()
          .map((json) => CircleCategoryModel.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to load categories');
    }
  }
}
