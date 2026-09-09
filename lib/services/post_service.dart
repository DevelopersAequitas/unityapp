import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/database_service.dart';

/// PostService - Handles post-related API calls
///
/// This service provides methods for:
/// - Fetching posts from feed
/// - Liking/unliking posts
/// - Adding comments to posts
class PostService {
  final ApiService _apiService = ApiService();

  /// Checks if response body is HTML (error page) instead of JSON
  bool _isHtmlResponse(String body) {
    if (body.isEmpty) return false;
    final trimmed = body.trim();
    return trimmed.startsWith('<!DOCTYPE') ||
        trimmed.startsWith('<!doctype') ||
        trimmed.startsWith('<html') ||
        trimmed.startsWith('<HTML');
  }

  /// Fetches posts from the feed with pagination and caching support
  ///
  /// API Endpoint: GET /posts/feed
  ///
  /// [page] - Page number for pagination (default: 1)
  /// [perPage] - Items per page (default: 20)
  ///
  /// Returns: Map with 'success' boolean, 'data' containing 'items' and 'pagination'
  ///
  /// Caching Strategy:
  /// - Each page is cached separately: cached_posts_feed_page_$page
  /// - Page 1 is also cached as main feed cache for offline support
  /// - If API fails, tries to load from cache
  Future<Map<String, dynamic>> fetchPosts({
    int page = 1,
    int perPage = 20,
  }) async {
    try {
      final response = await _apiService.get(
        '/posts/feed?page=$page&per_page=$perPage',
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return await _tryLoadCachedPosts(
          page,
          'Please login again to continue',
        );
      }

      // Check for authentication errors
      if (response.statusCode == 401 || response.statusCode == 403) {
        return await _tryLoadCachedPosts(
          page,
          'Please login again to continue',
        );
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return await _tryLoadCachedPosts(page, 'Response body is empty');
        }

        // Cache this page
        await DatabaseService.instance.set('cached_posts_feed_page_$page', responseBody);

        // Also cache page 1 as the main feed cache for quick reference
        if (page == 1) {
          await DatabaseService.instance.set('cached_posts_feed', responseBody);
          // Clear subsequent pages cache to avoid stale offline data
          await DatabaseService.instance.removeByPrefix('cached_posts_feed_page_');
          // Restore page 1 cache since we just cleared the prefix
          await DatabaseService.instance.set('cached_posts_feed_page_1', responseBody);
        }

        final data = jsonDecode(responseBody);

        // Extract items and pagination from response structure
        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items = responseData?['items'] as List<dynamic>? ?? [];
        final pagination =
            responseData?['pagination'] as Map<String, dynamic>? ?? {};

        return {
          'success': true,
          'data': {'items': items, 'pagination': pagination},
          'message': 'Posts fetched successfully',
        };
      } else {
        // Check if response is HTML before trying to parse JSON
        if (_isHtmlResponse(response.body)) {
          return await _tryLoadCachedPosts(
            page,
            'Please login again to continue',
          );
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return await _tryLoadCachedPosts(
            page,
            errorData['message'] ??
                errorData['error'] ??
                _apiService.extractErrorMessage(response),
          );
        } catch (e) {
          return await _tryLoadCachedPosts(
            page,
            _apiService.extractErrorMessage(response),
          );
        }
      }
    } catch (e) {
      // Check if error is due to HTML response
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return await _tryLoadCachedPosts(
          page,
          'Please login again to continue',
        );
      }
      return await _tryLoadCachedPosts(
        page,
        'Failed to load posts. Please check your connection and try again.',
      );
    }
  }

  /// Try to load posts from cache if offline or error occurs
  /// Tries to load specific page cache first, then falls back to page 1 cache
  Future<Map<String, dynamic>> _tryLoadCachedPosts(
    int page,
    String defaultMessage,
  ) async {
    try {
      // Try to load the specific page cache first
      final cachedData = await DatabaseService.instance.get('cached_posts_feed_page_$page');
      dynamic data = cachedData;
      
      // Fallback: If not found in SQLite, try SharedPreferences cache
      if (data == null) {
        final prefs = await SharedPreferences.getInstance();
        String? cachedStr = prefs.getString('cached_posts_feed_page_$page');
        if (cachedStr == null && page == 1) {
          cachedStr = prefs.getString('cached_posts_feed');
        }
        if (cachedStr != null) {
          data = jsonDecode(cachedStr);
        }
      }

      // If specific page cache not found and we are on page 1, try generic page 1 cache from SQLite
      if (data == null && page == 1) {
        data = await DatabaseService.instance.get('cached_posts_feed');
      }

      if (data != null) {
        Map<String, dynamic>? responseData;
        if (data is String) {
          try {
            data = jsonDecode(data);
          } catch (_) {}
        }
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items = responseData?['items'] as List<dynamic>? ?? [];
        final pagination =
            responseData?['pagination'] as Map<String, dynamic>? ?? {};

        return {
          'success': true,
          'data': {'items': items, 'pagination': pagination},
          'message': 'Loaded from offline cache - page $page',
        };
      }
    } catch (e) {
      debugPrint('Cache loading error: $e');
      // Cache parsing failed - will return error below
    }

    return {'success': false, 'message': defaultMessage};
  }

  /// Get cached posts for instant presentation on app startup
  Future<Map<String, dynamic>> getCachedPosts({int page = 1}) async {
    return await _tryLoadCachedPosts(page, 'No cache found');
  }

  /// Likes a post
  ///
  /// API Endpoint: POST /posts/{postId}/like
  ///
  /// Returns: Map with 'success' boolean, 'message' string, and 'like_count' in data
  Future<Map<String, dynamic>> likePost(String postId) async {
    try {
      final response = await _apiService.post(
        '/posts/$postId/like',
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final likeCount =
            data['data']?['like_count'] ?? data['like_count'] ?? 0;

        return {
          'success': true,
          'message': data['message'] ?? 'Post liked',
          'like_count': likeCount is int
              ? likeCount
              : int.tryParse(likeCount.toString()) ?? 0,
        };
      } else {
        // Check if response is HTML before trying to parse JSON
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = jsonDecode(response.body);
          return {
            'success': false,
            'message':
                errorData['message'] ??
                errorData['error'] ??
                _apiService.extractErrorMessage(response),
          };
        } catch (e) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      // Check if error is due to HTML response
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {'success': false, 'message': 'Please login again to continue'};
      }
      return {
        'success': false,
        'message': 'Error liking post: ${e.toString()}',
      };
    }
  }

  /// Unlikes a post
  ///
  /// API Endpoint: DELETE /posts/{postId}/like
  ///
  /// Returns: Map with 'success' boolean, 'message' string, and 'like_count' in data
  Future<Map<String, dynamic>> unlikePost(String postId) async {
    try {
      final response = await _apiService.delete(
        '/posts/$postId/like',
        requiresAuth: true,
      );

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        final responseBody = response.body;
        if (responseBody.isNotEmpty) {
          final data = jsonDecode(responseBody);
          final likeCount =
              data['data']?['like_count'] ?? data['like_count'] ?? 0;

          return {
            'success': true,
            'message': data['message'] ?? 'Post unliked',
            'like_count': likeCount is int
                ? likeCount
                : int.tryParse(likeCount.toString()) ?? 0,
          };
        } else {
          // Some APIs return 204 No Content on successful delete
          return {
            'success': true,
            'message': 'Post unliked',
            'like_count': 0, // Will be updated from server
          };
        }
      } else {
        final errorData = response.body.isNotEmpty
            ? jsonDecode(response.body)
            : <String, dynamic>{};
        return {
          'success': false,
          'message':
              errorData['message'] ??
              errorData['error'] ??
              'Failed to unlike post',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error unliking post: ${e.toString()}',
      };
    }
  }

  /// Fetches likes for a post
  ///
  /// API Endpoint: GET /posts/{postId}/likes
  ///
  /// [postId] - The ID of the post to fetch likes for
  /// [page] - Page number for pagination (default: 1)
  ///
  /// Returns: Map with 'success' boolean, 'data' containing 'items' and 'pagination'
  Future<Map<String, dynamic>> fetchLikes(String postId, {int page = 1}) async {
    try {
      final response = await _apiService.get(
        '/posts/$postId/likes?page=$page',
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      // Check for authentication errors
      if (response.statusCode == 401 || response.statusCode == 403) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {'success': false, 'message': 'Response body is empty'};
        }

        final data = jsonDecode(responseBody);

        // Extract items and pagination from response structure
        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items = responseData?['items'] as List<dynamic>? ?? [];
        final pagination =
            responseData?['pagination'] as Map<String, dynamic>? ?? {};

        return {
          'success': true,
          'data': {'items': items, 'pagination': pagination},
          'message': 'Likes fetched successfully',
        };
      } else {
        // Check if response is HTML before trying to parse JSON
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message':
                errorData['message'] ??
                errorData['error'] ??
                'Failed to fetch likes',
          };
        } catch (e) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      // Check if error is due to HTML response
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {'success': false, 'message': 'Please login again to continue'};
      }
      return {
        'success': false,
        'message': 'Error fetching likes: ${e.toString()}',
      };
    }
  }

  /// Fetches comments for a post
  ///
  /// API Endpoint: GET /posts/{postId}/comments
  ///
  /// [postId] - The ID of the post to fetch comments for
  /// [page] - Page number for pagination (default: 1)
  ///
  /// Returns: Map with 'success' boolean, 'data' containing 'items' and 'pagination'
  Future<Map<String, dynamic>> fetchComments(
    String postId, {
    String? requirementId,
    int page = 1,
  }) async {
    try {
      final Set<String> cacheKeys = {'post_comments_$postId'};
      if (requirementId != null && requirementId.isNotEmpty && requirementId != postId) {
        cacheKeys.add('req_comments_$requirementId');
      }

      List<dynamic> remoteItems = [];
      Map<String, dynamic> pagination = {};
      bool apiSucceeded = false;

      // Primary endpoint is the post comments endpoint
      final primaryEndpoint = '/posts/$postId/comments?page=$page';
      try {
        final response = await _apiService.get(
          primaryEndpoint,
          requiresAuth: true,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          apiSucceeded = true;
          final responseBody = response.body;
          if (responseBody.isNotEmpty) {
            final data = jsonDecode(responseBody);
            Map<String, dynamic>? responseData;
            if (data is Map<String, dynamic>) {
              if (data.containsKey('data') && data['data'] is Map) {
                responseData = data['data'] as Map<String, dynamic>;
              } else {
                responseData = data;
              }
            }
            final items = responseData?['items'] as List<dynamic>? ??
                (responseData?['data'] is List ? responseData!['data'] as List<dynamic> : []);
            if (items.isNotEmpty) {
              remoteItems.addAll(items);
            }
            if (pagination.isEmpty && responseData?['pagination'] != null) {
              pagination = responseData!['pagination'] as Map<String, dynamic>;
            }
          }
        }
      } catch (_) {}

      // Fallback endpoint only if primary failed and requirementId is provided
      if (!apiSucceeded && requirementId != null && requirementId.isNotEmpty && requirementId != postId) {
        try {
          final response = await _apiService.get(
            '/requirements/$requirementId/comments',
            requiresAuth: true,
          );
          if (response.statusCode == 200 || response.statusCode == 201) {
            final responseBody = response.body;
            if (responseBody.isNotEmpty) {
              final data = jsonDecode(responseBody);
              Map<String, dynamic>? responseData;
              if (data is Map<String, dynamic>) {
                if (data.containsKey('data') && data['data'] is Map) {
                  responseData = data['data'] as Map<String, dynamic>;
                } else {
                  responseData = data;
                }
              }
              final items = responseData?['items'] as List<dynamic>? ??
                  (responseData?['data'] is List ? responseData!['data'] as List<dynamic> : []);
              if (items.isNotEmpty) {
                remoteItems.addAll(items);
                if (pagination.isEmpty && responseData?['pagination'] != null) {
                  pagination = responseData!['pagination'] as Map<String, dynamic>;
                }
                break; // Stop querying additional endpoints if primary endpoint returned items
              }
            }
          }
        } catch (_) {}
      }

      final Map<String, dynamic> mergedMap = {};
      final Set<String> contentUserKeys = {};
      
      final allCandidateItems = [...remoteItems, ...cachedItems];
      final finalItems = <dynamic>[];

      for (var item in allCandidateItems) {
        if (item is Map<String, dynamic>) {
          final id = item['id']?.toString();
          final content = item['content']?.toString().trim() ?? '';
          final userId = item['user_id']?.toString() ?? item['userId']?.toString() ?? '';
          final key = '${userId}_$content';

          if (id != null && id.isNotEmpty) {
            if (mergedMap.containsKey(id)) continue;
            mergedMap[id] = item;
          }
          if (content.isNotEmpty && contentUserKeys.contains(key)) continue;
          if (content.isNotEmpty) contentUserKeys.add(key);

          finalItems.add(item);
        }
      }
      if (finalItems.isNotEmpty) {
        try {
          for (final key in cacheKeys) {
            await DatabaseService.instance.set(key, finalItems);
          }
        } catch (_) {}
      } else {
        // Fallback to cache ONLY if network request failed
        final Set<String> seenIds = {};
        for (final key in cacheKeys) {
          try {
            final cached = await DatabaseService.instance.get(key);
            if (cached != null) {
              List list = cached is List
                  ? cached
                  : (cached is String && cached.isNotEmpty ? jsonDecode(cached) : []);
              for (var item in list) {
                if (item is Map<String, dynamic>) {
                  final id = item['id']?.toString() ?? '';
                  final dedupeKey = id.isNotEmpty ? id : '${item['user_id']}_${item['content']}';
                  if (seenIds.add(dedupeKey)) {
                    finalItems.add(item);
                  }
                }
              }
            }
          } catch (_) {}
        }
      }

      return {
        'success': true,
        'data': {'items': finalItems, 'pagination': pagination},
        'message': 'Comments fetched successfully',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error fetching comments: ${e.toString()}',
      };
    }
  }

  /// Fetches posts for the current logged-in user
  ///
  /// API Endpoint: GET /profile/posts
  ///
  /// [page] - Page number for pagination (default: 1)
  ///
  /// Returns: Map with 'success' boolean, 'data' containing 'items' and 'pagination'
  Future<Map<String, dynamic>> fetchCurrentUserPosts({int page = 1}) async {
    try {
      final response = await _apiService.get(
        '/profile/posts?page=$page',
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      // Check for authentication errors
      if (response.statusCode == 401 || response.statusCode == 403) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {'success': false, 'message': 'Response body is empty'};
        }

        final data = jsonDecode(responseBody);

        // Extract items and pagination from response structure
        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items = responseData?['items'] as List<dynamic>? ?? [];
        final pagination =
            responseData?['pagination'] as Map<String, dynamic>? ?? {};

        return {
          'success': true,
          'data': {'items': items, 'pagination': pagination},
          'message': 'Current user posts fetched successfully',
        };
      } else {
        // Check if response is HTML before trying to parse JSON
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message':
                errorData['message'] ??
                errorData['error'] ??
                _apiService.extractErrorMessage(response),
          };
        } catch (e) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      // Check if error is due to HTML response
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {'success': false, 'message': 'Please login again to continue'};
      }
      return {
        'success': false,
        'message': 'Error fetching current user posts: ${e.toString()}',
      };
    }
  }

  /// Fetches posts for a specific user
  ///
  /// API Endpoint: GET /users/{userId}/posts
  ///
  /// [userId] - The ID of the user whose posts to fetch
  /// [page] - Page number for pagination (default: 1)
  ///
  /// Returns: Map with 'success' boolean, 'data' containing 'items' and 'pagination'
  Future<Map<String, dynamic>> fetchUserPosts(
    String userId, {
    int page = 1,
  }) async {
    try {
      final response = await _apiService.get(
        '/users/$userId/posts?page=$page',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {'success': false, 'message': 'Response body is empty'};
        }

        final data = jsonDecode(responseBody);

        // Extract items and pagination from response structure
        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items =
            responseData?['items'] as List<dynamic>? ??
            responseData?['posts'] as List<dynamic>? ??
            (responseData?['data'] is List
                ? (responseData?['data'] as List<dynamic>)
                : <dynamic>[]);
        final pagination =
            responseData?['pagination'] as Map<String, dynamic>? ?? {};

        return {
          'success': true,
          'data': {'items': items, 'pagination': pagination},
          'message': 'User posts fetched successfully',
        };
      } else {
        final errorData = response.body.isNotEmpty
            ? jsonDecode(response.body)
            : <String, dynamic>{};
        return {
          'success': false,
          'message':
              errorData['message'] ??
              errorData['error'] ??
              'Failed to fetch user posts',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error fetching user posts: ${e.toString()}',
      };
    }
  }

  /// Adds a comment to a post
  ///
  /// API Endpoint: POST /posts/{postId}/comments
  ///
  /// [postId] - The ID of the post to comment on
  /// [content] - The comment text
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  Future<Map<String, dynamic>> addComment(String postId, String content, {String? requirementId}) async {
    try {
      if (content.trim().isEmpty) {
        return {'success': false, 'message': 'Comment cannot be empty'};
      }

      Map<String, dynamic>? createdCommentData;
      String? successMessage;

      final targetEndpoint = (postId.isNotEmpty)
          ? '/posts/$postId/comments'
          : '/requirements/$requirementId/comments';

      try {
        final response = await _apiService.post(
          targetEndpoint,
          body: {'content': content.trim()},
          requiresAuth: true,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(response.body);
          successMessage = data['message'];
          createdCommentData = data['data'] is Map<String, dynamic> ? data['data'] : data;
        }
      } catch (_) {}

      // Fallback if primary endpoint failed
      if (createdCommentData == null && requirementId != null && requirementId.isNotEmpty && requirementId != postId) {
        try {
          final response = await _apiService.post(
            '/requirements/$requirementId/comments',
            body: {'content': content.trim()},
            requiresAuth: true,
          );
          if (response.statusCode == 200 || response.statusCode == 201) {
            final data = jsonDecode(response.body);
            successMessage = data['message']?.toString();
            createdCommentData = data['data'] is Map<String, dynamic> ? data['data'] as Map<String, dynamic> : data as Map<String, dynamic>;
            break; // Stop after first successful creation to prevent duplicate comments
          }
        } catch (_) {}
      }

      if (createdCommentData != null) {
        try {
          final newCommentObj = CommentModel.fromJson(createdCommentData).toJson();
          final keys = {'post_comments_$postId'};
          if (requirementId != null && requirementId.isNotEmpty && requirementId != postId) {
            keys.add('req_comments_$requirementId');
          }
          for (final key in keys) {
            final cached = await DatabaseService.instance.get(key);
            List currentList = [];
            if (cached is List) {
              currentList = cached;
            } else if (cached is String && cached.isNotEmpty) {
              currentList = jsonDecode(cached);
            }
            final map = <String, dynamic>{};
            for (var item in currentList) {
              if (item is Map) {
                final id = item['id']?.toString() ?? '';
                if (id.isNotEmpty) map[id] = item;
              }
            }
            final newId = newCommentObj['id']?.toString() ?? '';
            if (newId.isNotEmpty) {
              map[newId] = newCommentObj;
            }
            await DatabaseService.instance.set(key, map.values.toList());
          }
        } catch (_) {}

        return {
          'success': true,
          'message': successMessage ?? 'Comment added successfully',
          'data': createdCommentData,
        };
      } else {
        return {
          'success': false,
          'message': 'Failed to add comment',
        };
      }
    } catch (e) {
      return {
        'success': false,
        'message': 'Error adding comment: ${e.toString()}',
      };
    }
  }

  /// Deletes a post
  ///
  /// API Endpoint: DELETE /posts/{postId}
  ///
  /// [postId] - The ID of the post to delete
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  Future<Map<String, dynamic>> deletePost(String postId) async {
    try {
      final response = await _apiService.delete(
        '/posts/$postId',
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      if (response.statusCode == 200 ||
          response.statusCode == 201 ||
          response.statusCode == 204) {
        final responseBody = response.body;
        if (responseBody.isNotEmpty) {
          try {
            final data = jsonDecode(responseBody);
            return {
              'success': true,
              'message': data['message'] ?? 'Post deleted successfully',
            };
          } catch (e) {
            // If JSON parsing fails but status is success, still return success
            return {'success': true, 'message': 'Post deleted successfully'};
          }
        } else {
          // Some APIs return 204 No Content on successful delete
          return {'success': true, 'message': 'Post deleted successfully'};
        }
      } else {
        // Check if response is HTML before trying to parse JSON
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message':
                errorData['message'] ??
                errorData['error'] ??
                'Failed to delete post',
          };
        } catch (e) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      // Check if error is due to HTML response
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {'success': false, 'message': 'Please login again to continue'};
      }
      return {
        'success': false,
        'message': 'Error deleting post: ${e.toString()}',
      };
    }
  }

  /// Updates a user-created post
  ///
  /// API Endpoint: PUT /posts/{postId}
  ///
  /// [postId] - The ID of the post to update
  /// [contentText] - The text content of the post (optional)
  /// [visibility] - Visibility string (optional: public, connections, members, circle, private)
  /// [tags] - List of tags (optional)
  /// [circleId] - Circle ID if visibility is restricted to a circle (optional)
  /// [media] - List of media objects (optional)
  ///
  /// Returns: Map with 'success' boolean and 'message' string
  Future<Map<String, dynamic>> editPost(
    String postId, {
    String? contentText,
    String? visibility,
    List<String>? tags,
    String? circleId,
    List<Map<String, dynamic>>? media,
  }) async {
    try {
      final requestBody = <String, dynamic>{};
      if (contentText != null) {
        requestBody['content_text'] = contentText.isEmpty ? '\u200B' : contentText;
      }
      if (visibility != null) {
        requestBody['visibility'] = visibility;
      }
      if (tags != null) {
        requestBody['tags'] = tags;
      }
      if (circleId != null) {
        requestBody['circle_id'] = circleId;
      }
      if (media != null) {
        requestBody['media'] = media;
      }

      final response = await _apiService.put(
        '/posts/$postId',
        body: requestBody,
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isNotEmpty) {
          final data = jsonDecode(responseBody);
          return {
            'success': true,
            'message': data['message'] ?? 'Post updated successfully',
            'data': data['data'],
          };
        }
        return {
          'success': true,
          'message': 'Post updated successfully',
        };
      } else {
        // Check if response is HTML before trying to parse JSON
        if (_isHtmlResponse(response.body)) {
          return {
            'success': false,
            'message': 'Please login again to continue',
          };
        }

        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message':
                errorData['message'] ??
                errorData['error'] ??
                _apiService.extractErrorMessage(response),
          };
        } catch (e) {
          return {
            'success': false,
            'message': _apiService.extractErrorMessage(response),
          };
        }
      }
    } catch (e) {
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {'success': false, 'message': 'Please login again to continue'};
      }
      return {
        'success': false,
        'message': 'Error updating post: ${e.toString()}',
      };
    }
  }

  /// Fetches activity creatives for the current logged-in user
  ///
  /// API Endpoint: GET /my/activity-creatives
  ///
  /// Returns: Map with 'success' boolean, and 'items' list
  Future<Map<String, dynamic>> fetchActivityCreatives() async {
    try {
      final response = await _apiService.get(
        '/my/activity-creatives',
        requiresAuth: true,
      );

      // Check for HTML response (authentication error page)
      if (_isHtmlResponse(response.body)) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      // Check for authentication errors
      if (response.statusCode == 401 || response.statusCode == 403) {
        return {'success': false, 'message': 'Please login again to continue'};
      }

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {'success': false, 'message': 'Response body is empty'};
        }

        final data = jsonDecode(responseBody);

        Map<String, dynamic>? responseData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            responseData = data['data'] as Map<String, dynamic>;
          } else {
            responseData = data;
          }
        }

        final items =
            responseData?['items'] as List<dynamic>? ??
            data['items'] as List<dynamic>? ??
            (data['data'] is List
                ? data['data'] as List<dynamic>
                : <dynamic>[]);

        return {
          'success': true,
          'items': items,
          'message': 'Activity creatives fetched successfully',
        };
      } else {
        try {
          final errorData = response.body.isNotEmpty
              ? jsonDecode(response.body)
              : <String, dynamic>{};
          return {
            'success': false,
            'message':
                errorData['message'] ??
                errorData['error'] ??
                'Failed to fetch activity creatives',
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to fetch activity creatives',
          };
        }
      }
    } catch (e) {
      // Check if error is due to HTML response
      if (e.toString().contains('FormatException') ||
          e.toString().contains('DOCTYPE') ||
          e.toString().contains('Unexpected character')) {
        return {'success': false, 'message': 'Please login again to continue'};
      }
      return {
        'success': false,
        'message': 'Error fetching activity creatives: ${e.toString()}',
      };
    }
  }

  /// Fetches a single post by its ID
  /// API Endpoint: GET /posts/{postId}
  Future<Map<String, dynamic>> fetchPostById(String postId) async {
    try {
      final response = await _apiService.get(
        '/posts/$postId',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final responseBody = response.body;
        if (responseBody.isEmpty) {
          return {'success': false, 'message': 'Response body is empty'};
        }

        final data = jsonDecode(responseBody);
        Map<String, dynamic>? postData;
        if (data is Map<String, dynamic>) {
          if (data.containsKey('data') && data['data'] is Map) {
            postData = data['data'] as Map<String, dynamic>;
          } else {
            postData = data;
          }
        }

        if (postData != null) {
          final postModel = PostModel.fromJson(postData);
          return {
            'success': true,
            'post': postModel,
            'message': 'Post fetched successfully',
          };
        }
      }
      return {
        'success': false,
        'message': _apiService.extractErrorMessage(response),
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error fetching post: ${e.toString()}',
      };
    }
  }
}
