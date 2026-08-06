import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/database_service.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/models/post_model.dart';
import '../models/requirement_model.dart';

abstract class RequirementRemoteDataSource {
  Future<List<RequirementModel>> getIncompletedRequirements();
  Future<List<RequirementModel>> getMyRequirements();
  Future<void> completeRequirement(String id, {String? subject});
  Future<void> fulfillRequirement(String id, String message);
  Future<void> createRequirement({
    required String subject,
    required String description,
    required String category,
    required String regionLabel,
    required String cityName,
    required String? mediaId,
  });
  Future<RequirementModel> getRequirementById(String id);
  Future<List<CommentModel>> getRequirementComments(String id, {String? postId});
  Future<CommentModel> addRequirementComment(String id, String comment, {String? postId});
}

class RequirementRemoteDataSourceImpl implements RequirementRemoteDataSource {
  final ApiService apiService;

  RequirementRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<RequirementModel>> getIncompletedRequirements() async {
    for (final endpoint in ['/timeline/requirements', '/requirements/incompleted']) {
      try {
        final response = await apiService.get(
          endpoint,
          requiresAuth: true,
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          final data = jsonDecode(response.body);
          if (data['status'] == true || data['success'] == true || data['data'] != null) {
            List items = [];
            final rawData = data['data'] ?? data['requirements'];
            if (rawData is List) {
              items = rawData;
            } else if (rawData is Map) {
              if (rawData['requirements'] is List) {
                items = rawData['requirements'];
              } else if (rawData['items'] is List) {
                items = rawData['items'];
              }
            } else if (data['requirements'] is List) {
              items = data['requirements'];
            }
            if (items.isNotEmpty) {
              return items
                  .map((json) => RequirementModel.fromJson(json as Map<String, dynamic>))
                  .toList();
            }
          }
        }
      } catch (_) {}
    }
    return [];
  }

  @override
  Future<List<RequirementModel>> getMyRequirements() async {
    final response = await apiService.get(
      '/activities/requirements?filter=my',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      List<dynamic> items = [];

      if (data is Map<String, dynamic>) {
        if (data.containsKey('data') && data['data'] is Map) {
          final dataMap = data['data'] as Map<String, dynamic>;
          if (dataMap.containsKey('items') && dataMap['items'] is List) {
            items = dataMap['items'];
          }
        } else if (data.containsKey('items') && data['items'] is List) {
          items = data['items'];
        } else if (data.containsKey('data') && data['data'] is List) {
          items = data['data'];
        }
      } else if (data is List) {
        items = data;
      }

      return items
          .map((json) => RequirementModel.fromJson(json))
          .toList();
    } else {
      throw Exception('Failed to fetch my requirements (Status: ${response.statusCode})');
    }
  }

  @override
  Future<void> createRequirement({
    required String subject,
    required String description,
    required String category,
    required String regionLabel,
    required String cityName,
    required String? mediaId,
  }) async {
    final body = {
      'subject': subject,
      'description': description,
      'category': category,
      'region_label': regionLabel,
      'city_name': cityName,
      if (mediaId != null && mediaId.isNotEmpty) 'media_id': mediaId,
      'status': 'open',
    };

    final response = await apiService.post(
      '/activities/requirements',
      body: body,
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<void> completeRequirement(String id, {String? subject}) async {
    final response = await apiService.patch(
      '/requirements/$id/close',
      body: {'status': 'completed'},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to complete requirement');
    }

    // Post to timeline / feed on completion
    try {
      final postContent = subject != null && subject.isNotEmpty
          ? '🎉 Requirement Completed: "$subject"'
          : '🎉 A requirement has been successfully completed!';
      await apiService.post(
        '/posts',
        body: {'content': postContent},
        requiresAuth: true,
      );
    } catch (_) {
      // Ignore timeline post error if primary completion API succeeded
    }
  }

  @override
  Future<void> fulfillRequirement(String id, String message) async {
    final response = await apiService.post(
      '/requirements/$id/fulfill',
      body: {'message': message},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to fulfill requirement');
    }
  }

  @override
  Future<RequirementModel> getRequirementById(String id) async {
    RequirementModel? model;
    try {
      final response = await apiService.get(
        '/requirements/$id',
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        if (data['status'] == true && data['data'] != null) {
          model = RequirementModel.fromJson(data['data']);
        }
      }
    } catch (_) {}

    // Fallback: If postId is missing, search /timeline/requirements to find the matching post_id
    if (model == null || model.postId == null || model.postId!.isEmpty) {
      try {
        final timelineReqs = await getIncompletedRequirements();
        final match = timelineReqs.firstWhere((r) => r.id == id, orElse: () => model!);
        if (match.postId != null && match.postId!.isNotEmpty) {
          if (model != null) {
            model = RequirementModel(
              id: model.id,
              postId: match.postId,
              subject: model.subject,
              description: model.description,
              media: model.media,
              cityName: model.cityName,
              regionLabel: model.regionLabel,
              category: model.category,
              status: model.status,
              submittedAt: model.submittedAt,
              user: model.user,
            );
          } else {
            model = match;
          }
        }
      } catch (_) {}
    }

    if (model != null) return model;
    throw Exception('Failed to fetch requirement');
  }

  @override
  Future<List<CommentModel>> getRequirementComments(String id, {String? postId}) async {
    final cacheKeys = ['req_comments_$id', 'post_comments_$id'];
    if (postId != null && postId.isNotEmpty) {
      cacheKeys.add('req_comments_$postId');
      cacheKeys.add('post_comments_$postId');
    }

    // Primary endpoint: postId wins (same endpoint used for posting)
    final endpoint = (postId != null && postId.isNotEmpty)
        ? '/posts/$postId/comments'
        : '/requirements/$id/comments';

    List<CommentModel>? serverComments;
    try {
      final response = await apiService.get(endpoint, requiresAuth: true);
      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        List items = [];
        if (data is Map<String, dynamic>) {
          if (data['data'] is Map && data['data']['items'] is List) {
            items = data['data']['items'];
          } else if (data['data'] is List) {
            items = data['data'];
          } else if (data['items'] is List) {
            items = data['items'];
          }
        } else if (data is List) {
          items = data;
        }
        serverComments = items
            .whereType<Map>()
            .map((json) => CommentModel.fromJson(Map<String, dynamic>.from(json)))
            .toList();
      }
    } catch (_) {}

    // Server is the source of truth — if it responded, use its data and update cache
    if (serverComments != null) {
      try {
        final jsonList = serverComments.map((c) => c.toJson()).toList();
        for (final key in cacheKeys) {
          await DatabaseService.instance.set(key, jsonList);
        }
      } catch (_) {}
      return serverComments;
    }

    // Fallback: read local cache only when server is unreachable
    final Map<String, CommentModel> localMap = {};
    for (final key in cacheKeys) {
      try {
        final cached = await DatabaseService.instance.get(key);
        if (cached == null) continue;
        List decoded = cached is List
            ? cached
            : (cached is String && cached.isNotEmpty ? jsonDecode(cached) : []);
        for (final json in decoded) {
          if (json is Map) {
            final c = CommentModel.fromJson(Map<String, dynamic>.from(json));
            localMap.putIfAbsent(c.id, () => c);
          }
        }
      } catch (_) {}
    }
    return localMap.values.toList();
  }

  @override
  Future<CommentModel> addRequirementComment(String id, String comment, {String? postId}) async {
    await MembersCacheService.instance.getCurrentUserProfile();
    final currentUserId = MembersCacheService.instance.currentUserId ?? '';
    final currentUserName = MembersCacheService.instance.currentUserDisplayName ?? 'You';
    final currentUserAvatar = MembersCacheService.instance.currentUserAvatarUrl ?? '';

    // POST to exactly ONE endpoint — postId takes priority as the shared timeline post
    final endpoint = (postId != null && postId.isNotEmpty)
        ? '/posts/$postId/comments'
        : '/requirements/$id/comments';

    CommentModel? newComment;
    try {
      final response = await apiService.post(
        endpoint,
        body: {'content': comment},
        requiresAuth: true,
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = jsonDecode(response.body);
        final jsonMap = data['data'] is Map<String, dynamic> ? data['data'] : data;
        if (jsonMap is Map<String, dynamic>) {
          newComment = CommentModel.fromJson(jsonMap);
        }
      }
    } catch (_) {}

    // Ensure user info is filled in even if server returns blank author fields
    if (newComment == null || newComment.userId.isEmpty || newComment.userName == 'You' || newComment.userName == 'Unknown User') {
      newComment = CommentModel(
        id: newComment?.id.isNotEmpty == true ? newComment!.id : DateTime.now().millisecondsSinceEpoch.toString(),
        userId: currentUserId.isNotEmpty ? currentUserId : (newComment?.userId ?? ''),
        userName: (currentUserName.isNotEmpty && currentUserName != 'You') ? currentUserName : (newComment?.userName ?? 'You'),
        userAvatar: currentUserAvatar.isNotEmpty ? currentUserAvatar : (newComment?.userAvatar ?? ''),
        content: newComment?.content.isNotEmpty == true ? newComment!.content : comment,
        timestamp: newComment?.timestamp ?? DateTime.now(),
      );
    }

    // Update local cache
    try {
      final cacheKeys = {'req_comments_$id', 'post_comments_$id'};
      if (postId != null && postId.isNotEmpty) {
        cacheKeys.add('req_comments_$postId');
        cacheKeys.add('post_comments_$postId');
      }
      for (final key in cacheKeys) {
        final cached = await DatabaseService.instance.get(key);
        List existing = [];
        if (cached is List) {
          existing = cached;
        }
        final asMap = Map<String, dynamic>.fromEntries(
          existing.whereType<Map>().map((e) => MapEntry(e['id']?.toString() ?? '', Map<String, dynamic>.from(e))),
        );
        asMap[newComment.id] = newComment.toJson();
        await DatabaseService.instance.set(key, asMap.values.toList());
      }
    } catch (_) {}

    return newComment;
  }
}
