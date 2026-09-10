import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/post_detail/domain/repositories/post_detail_repository.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/api_service.dart';

class PostDetailRepositoryImpl implements PostDetailRepository {
  final ApiService _apiService;

  PostDetailRepositoryImpl(this._apiService);

  @override
  Future<List<CommentModel>> getComments(String postId) async {
    final response = await _apiService.get(
      ApiEndpoints.postComments(postId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final rawItems = data['data']?['items'] ?? data['items'] ?? (data['data'] is List ? data['data'] : []);
      final items = (rawItems is List) ? rawItems : [];
      return items
          .map((item) => CommentModel.fromJson(item as Map<String, dynamic>))
          .toList();
    }
    throw Exception('Failed to load comments');
  }

  @override
  Future<List<LikeModel>> getLikes(String postId) async {
    final response = await _apiService.get(
      ApiEndpoints.postLikes(postId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final rawItems = data['data']?['items'] ?? data['items'] ?? (data['data'] is List ? data['data'] : []);
      final items = (rawItems is List) ? rawItems : [];
      
      return items.map((item) => LikeModel.fromJson(item as Map<String, dynamic>)).toList();
    }
    throw Exception('Failed to load likes');
  }

  @override
  Future<int> likePost(String postId) async {
    final response = await _apiService.post(
      ApiEndpoints.postLike(postId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      return data['data']?['like_count'] ?? data['like_count'] ?? 0;
    }
    throw Exception('Failed to like post');
  }

  @override
  Future<int> unlikePost(String postId) async {
    final response = await _apiService.delete(
      ApiEndpoints.postLike(postId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        response.statusCode == 204) {
      if (response.body.isNotEmpty) {
        final data = jsonDecode(response.body);
        return data['data']?['like_count'] ?? data['like_count'] ?? 0;
      }
      return 0;
    }
    throw Exception('Failed to unlike post');
  }

  @override
  Future<void> addComment(String postId, String content) async {
    final response = await _apiService.post(
      ApiEndpoints.postComments(postId),
      body: {'content': content.trim()},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final errorData = jsonDecode(response.body);
      throw Exception(errorData['message'] ?? 'Failed to add comment');
    }
  }

  @override
  Future<void> deletePost(String postId) async {
    final response = await _apiService.delete(
      ApiEndpoints.post(postId),
      requiresAuth: true,
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      throw Exception('Failed to delete post');
    }
  }

  @override
  Future<Map<String, String?>> getCurrentUser() async {
    try {
      final response = await _apiService.get('/profile', requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final payload = data['data'] ?? data;
        if (payload is! Map) return {};
        final root = Map<String, dynamic>.from(payload);
        final nestedUser = root['user'];
        final userMap = nestedUser is Map
            ? Map<String, dynamic>.from(nestedUser)
            : root;

        final userId = userMap['id']?.toString() ?? root['id']?.toString();
        final displayName =
            _parseSessionDisplayName(userMap) ?? _parseSessionDisplayName(root);

        return {'id': userId, 'displayName': displayName};
      }
    } catch (e) {
      // Ignore
    }
    return {};
  }

  @override
  Future<bool> blockUser(String userId) async {
    try {
      final response = await _apiService.post(
        '/peers/$userId/block',
        body: {'reason': 'Blocked from post detail'},
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        return data['success'] ?? false;
      }
    } catch (e) {
      // Ignore
    }
    return false;
  }

  String? _parseSessionDisplayName(Map<String, dynamic> m) {
    for (final k in [
      'display_name',
      'displayName',
      'name',
      'full_name',
      'fullName',
    ]) {
      final v = m[k];
      if (v != null) {
        final s = v.toString().trim();
        if (s.isNotEmpty) return s;
      }
    }
    final fn = '${m['first_name'] ?? m['firstName'] ?? ''}'.trim();
    final ln = '${m['last_name'] ?? m['lastName'] ?? ''}'.trim();
    final combined = '$fn $ln'.trim();
    if (combined.isNotEmpty) return combined;
    final email = m['email']?.toString().trim();
    if (email != null && email.contains('@')) return email.split('@').first;
    return null;
  }
}
