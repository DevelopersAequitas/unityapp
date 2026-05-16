import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/services/api_service.dart';
import '../models/circle_details_model.dart';

abstract class CircleDetailsRemoteDataSource {
  Future<CircleDetailsModel> fetchCircleDetails(String circleId);
  Future<List<CircleMemberModel>> fetchCircleMembers(String circleId);
  Future<List<Map<String, dynamic>>> fetchMyJoinRequests();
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
}

