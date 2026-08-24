import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/members_cache_service.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/core/constants/app_environment.dart';
import '../models/p2p_meeting_dto.dart';

abstract class P2PMeetingRemoteDataSource {
  Future<List<P2PMeetingDTO>> getP2PMeetings({required String filter});
  Future<String> uploadMedia(File file);
  Future<Map<String, dynamic>> submitP2PMeeting({
    required String peerUserId,
    required String peerUserName,
    required DateTime meetingDate,
    required String meetingPlace,
    required String remarks,
    List<String>? mediaFileIds,
  });
  Future<void> uploadActivityCreative({
    required String activityId,
    required String postId,
    required File creativeImage,
  });
}

class P2PMeetingRemoteDataSourceImpl implements P2PMeetingRemoteDataSource {
  final ApiService apiService;

  const P2PMeetingRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<P2PMeetingDTO>> getP2PMeetings({required String filter}) async {
    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please login again to continue');
    }

    final currentUserId =
        await MembersCacheService.instance.getCurrentUserId() ?? '';

    final response = await apiService.get(
      ApiEndpoints.p2pMeetingsWithFilter(filter),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decodedData = jsonDecode(response.body);
      final List<dynamic> items = _extractItems(decodedData);

      final isInitiated = filter == 'given';
      return items
          .whereType<Map<String, dynamic>>()
          .map(
            (item) => P2PMeetingDTO.fromJson(
              item,
              currentUserId,
              isInitiated: isInitiated,
            ),
          )
          .toList();
    } else {
      throw Exception(
        'Failed to load meetings (Status: ${response.statusCode})',
      );
    }
  }

  @override
  Future<String> uploadMedia(File file) async {
    final profileService = ProfileService();
    final result = await profileService.uploadFile(file);
    if (result['success'] == true) {
      final fileId = result['file_id']?.toString();
      if (fileId != null) {
        return fileId;
      }
    }
    throw Exception(result['message'] ?? 'Failed to upload media');
  }

  @override
  Future<Map<String, dynamic>> submitP2PMeeting({
    required String peerUserId,
    required String peerUserName,
    required DateTime meetingDate,
    required String meetingPlace,
    required String remarks,
    List<String>? mediaFileIds,
  }) async {
    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please login again to continue');
    }

    // Format date: YYYY-MM-DD
    final formattedDate =
        "${meetingDate.year}-${meetingDate.month.toString().padLeft(2, '0')}-${meetingDate.day.toString().padLeft(2, '0')}";

    final Map<String, dynamic> body = {
      'peer_user_id': peerUserId,
      'peer_name': peerUserName,
      'meeting_date': formattedDate,
      'meeting_place': meetingPlace.trim(),
      'remarks': remarks.trim(),
    };

    if (mediaFileIds != null && mediaFileIds.isNotEmpty) {
      body['media'] = mediaFileIds.map((id) => {'file_id': id}).toList();
      body['media_file_ids'] = mediaFileIds;
      body['media_file_id'] = mediaFileIds.first;
      body['media_type'] = 'image';
    }

    debugPrint('📝 P2P_MEETING_SUBMIT_START: payload=$body');

    final response = await apiService.post(
      ApiEndpoints.p2pMeetings,
      body: body,
      requiresAuth: true,
    );

    debugPrint(
      '📨 P2P_MEETING_SUBMIT_RESPONSE: statusCode=${response.statusCode}, body=${response.body}',
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      String errorMessage = 'Failed to submit meeting';
      try {
        if (response.body.isNotEmpty) {
          final errorData = jsonDecode(response.body);
          errorMessage =
              errorData['message'] ?? errorData['error'] ?? errorMessage;
        }
      } catch (_) {}
      throw Exception(errorMessage);
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return decoded;
      }
    } catch (_) {}
    return {};
  }

  @override
  Future<void> uploadActivityCreative({
    required String activityId,
    required String postId,
    required File creativeImage,
  }) async {
    // Only upload activity creative for Peers Global app (disabled in Fempreneur and Greenpreneur)
    if (AppEnvironment.product != Product.peers) return;

    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please login again to continue');
    }

    final endpoints = ['/activity-creatives', '/my/activity-creatives'];
    dynamic lastError;

    for (final endpoint in endpoints) {
      try {
        final uri = Uri.parse('${ApiEndpoints.baseUrl}$endpoint');
        final request = http.MultipartRequest('POST', uri);

        request.headers['Authorization'] = 'Bearer $token';
        request.headers['Accept'] = 'application/json';

        request.fields['activity_type'] = 'P2PMeeting';
        request.fields['activity_id'] = activityId;
        request.fields['post_id'] = postId;
        request.fields['title'] = 'P2P Meeting Creative';
        request.fields['description'] = 'Creative generated from Flutter';
        request.fields['meta[template]'] = 'requirement_creative';
        request.fields['meta[source]'] = 'flutter';

        final fileBytes = await creativeImage.readAsBytes();
        final fileName = creativeImage.path.split('/').last;

        request.files.add(
          http.MultipartFile.fromBytes(
            'creative_image',
            fileBytes,
            filename: fileName,
            contentType: http.MediaType('image', 'png'),
          ),
        );
        request.files.add(
          http.MultipartFile.fromBytes(
            'creative_media',
            fileBytes,
            filename: fileName,
            contentType: http.MediaType('image', 'png'),
          ),
        );

        debugPrint(
          '📝 UPLOADING_ACTIVITY_CREATIVE: uri=$uri, activityId=$activityId, postId=$postId',
        );
        final streamedResponse = await request.send();
        final response = await http.Response.fromStream(streamedResponse);
        debugPrint(
          '📨 UPLOADING_ACTIVITY_CREATIVE_RESPONSE: statusCode=${response.statusCode}, body=${response.body}',
        );

        if (response.statusCode == 200 || response.statusCode == 201) {
          return;
        } else {
          lastError = 'Status ${response.statusCode}: ${response.body}';
        }
      } catch (e) {
        lastError = e;
      }
    }

    throw Exception('Failed to upload activity creative: $lastError');
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return dataMap['items'] as List<dynamic>;
        }
      } else if (data.containsKey('items') && data['items'] is List) {
        return data['items'] as List<dynamic>;
      } else if (data.containsKey('data') && data['data'] is List) {
        return data['data'] as List<dynamic>;
      }
    } else if (data is List) {
      return data;
    }
    return [];
  }
}
