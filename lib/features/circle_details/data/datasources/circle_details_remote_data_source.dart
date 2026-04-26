import 'dart:convert';
import 'package:unity/services/api_service.dart';
import 'package:unity/models/circle_model.dart';

abstract class CircleDetailsRemoteDataSource {
  Future<Map<String, dynamic>> fetchCircleDetails(String circleId);
  Future<List<Map<String, dynamic>>> fetchCircleMembers(String circleId);
  Future<List<Map<String, dynamic>>> fetchMyJoinRequests();
}

class CircleDetailsRemoteDataSourceImpl implements CircleDetailsRemoteDataSource {
  final ApiService apiService;
  CircleDetailsRemoteDataSourceImpl(this.apiService);

  @override
  Future<Map<String, dynamic>> fetchCircleDetails(String circleId) async {
    final response = await apiService.get('/circles/$circleId', requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded is Map<String, dynamic> ? (decoded['data'] ?? decoded) : decoded;
      if (data is Map<String, dynamic>) {
        return data;
      }
      throw Exception('Invalid data format for circle details');
    }
    throw Exception('Failed to fetch circle details');
  }

  @override
  Future<List<Map<String, dynamic>>> fetchCircleMembers(String circleId) async {
    final response = await apiService.get('/circles/$circleId/members', requiresAuth: true);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final decoded = jsonDecode(response.body);
      final data = decoded is Map<String, dynamic> ? (decoded['data'] ?? decoded) : decoded;
      
      final dynamic itemsDynamic = data is Map<String, dynamic> ? (data['items'] ?? data) : data;
      if (itemsDynamic is List) {
        return List<Map<String, dynamic>>.from(itemsDynamic.whereType<Map<String, dynamic>>());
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
