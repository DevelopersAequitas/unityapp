import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/profile_service.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import '../models/testimonial_dto.dart';

abstract class TestimonialRemoteDataSource {
  Future<List<TestimonialDto>> getTestimonials({required String filter});
  Future<List<TestimonialDto>> getUserTestimonials({
    required String userId,
    int page = 1,
    int perPage = 10,
  });
  Future<String> uploadMedia(File file);
  Future<void> submitTestimonial({
    required String toUserId,
    required String content,
    String? mediaId,
    String? referralId,
  });
}

class TestimonialRemoteDataSourceImpl implements TestimonialRemoteDataSource {
  final ApiService apiService;

  const TestimonialRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<TestimonialDto>> getTestimonials({required String filter}) async {
    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please login again to continue');
    }

    final response = await apiService.get(
      ApiEndpoints.testimonialsWithFilter(filter),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decodedData = jsonDecode(response.body);
      final List<dynamic> items = _extractItems(decodedData);
      
      final isGiven = filter == 'given';
      return items
          .whereType<Map<String, dynamic>>()
          .map((item) => TestimonialDto.fromJson(item, isGiven))
          .toList();
    } else {
      throw Exception('Failed to load testimonials (Status: ${response.statusCode})');
    }
  }

  @override
  Future<List<TestimonialDto>> getUserTestimonials({
    required String userId,
    int page = 1,
    int perPage = 10,
  }) async {
    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please login again to continue');
    }

    final endpoint =
        '${ApiEndpoints.userTestimonials(userId)}?page=$page&per_page=$perPage';
    debugPrint('📡 FETCH_USER_TESTIMONIALS: $endpoint');

    final response = await apiService.get(
      endpoint,
      requiresAuth: true,
    );

    debugPrint(
      '📨 FETCH_USER_TESTIMONIALS_RESPONSE: statusCode=${response.statusCode}',
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final decodedData = jsonDecode(response.body);
      final List<dynamic> items = _extractItems(decodedData);
      debugPrint('📦 Extracted ${items.length} user testimonials for userId=$userId');

      return items
          .whereType<Map<String, dynamic>>()
          .map((item) => TestimonialDto.fromJson(item, false))
          .toList();
    } else {
      throw Exception(
        'Failed to load user testimonials (Status: ${response.statusCode})',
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
  Future<void> submitTestimonial({
    required String toUserId,
    required String content,
    String? mediaId,
    String? referralId,
  }) async {
    final authStorage = AuthStorage();
    final token = await authStorage.getToken();
    if (token == null || token.isEmpty) {
      throw Exception('Please login again to continue');
    }

    final Map<String, dynamic> body = {
      'to_user_id': toUserId,
      'content': content.trim(),
      if (mediaId != null && mediaId.isNotEmpty) 'media_id': mediaId,
      if (referralId != null && referralId.isNotEmpty) 'referral_id': referralId,
    };

    debugPrint('📝 TESTIMONIAL_SUBMIT_START: payload=$body');

    final response = await apiService.post(
      ApiEndpoints.testimonials,
      body: body,
      requiresAuth: true,
    );

    debugPrint('📨 TESTIMONIAL_SUBMIT_RESPONSE: statusCode=${response.statusCode}, body=${response.body}');

    if (response.statusCode != 200 && response.statusCode != 201) {
      String errorMessage = 'Failed to submit testimonial';
      try {
        if (response.body.isNotEmpty) {
          final errorData = jsonDecode(response.body);
          errorMessage = errorData['message'] ?? errorData['error'] ?? errorMessage;
        }
      } catch (_) {}
      throw Exception(errorMessage);
    }
  }

  List<dynamic> _extractItems(dynamic data) {
    if (data is Map<String, dynamic>) {
      if (data.containsKey('data') && data['data'] is Map) {
        final dataMap = data['data'] as Map<String, dynamic>;
        if (dataMap.containsKey('testimonials') && dataMap['testimonials'] is List) {
          return dataMap['testimonials'] as List<dynamic>;
        }
        if (dataMap.containsKey('items') && dataMap['items'] is List) {
          return dataMap['items'] as List<dynamic>;
        }
        if (dataMap.containsKey('data') && dataMap['data'] is List) {
          return dataMap['data'] as List<dynamic>;
        }
      } else if (data.containsKey('testimonials') && data['testimonials'] is List) {
        return data['testimonials'] as List<dynamic>;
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
