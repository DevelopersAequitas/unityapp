import 'dart:convert';
import 'package:unity/services/api_service.dart';

/// PostService - Service for fetching posts from API
class PostService {
  final ApiService _apiService = ApiService();

  /// Fetches posts from the feed endpoint
  /// 
  /// [page] - Page number for pagination (default: 1)
  /// 
  /// Returns a map with:
  /// - success: bool
  /// - data: Map containing items and pagination
  /// - message: String (error message if any)
  Future<Map<String, dynamic>> fetchPosts({int page = 1}) async {
    try {
      final response = await _apiService.get(
        '/posts/feed?page=$page',
        requiresAuth: true,
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': true,
          'data': data['data'] ?? data,
          'message': null,
        };
      } else {
        final errorData = jsonDecode(response.body);
        return {
          'success': false,
          'data': null,
          'message': errorData['message'] ?? 'Failed to fetch posts',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'data': null,
        'message': 'Error fetching posts: ${e.toString()}',
      };
    }
  }
}

