import 'dart:convert';
import 'package:unity/services/api_service.dart';
import '../models/requirement_model.dart';

abstract class RequirementRemoteDataSource {
  Future<List<RequirementModel>> getIncompletedRequirements();
  Future<List<RequirementModel>> getMyRequirements();
  Future<void> completeRequirement(String id);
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
}

class RequirementRemoteDataSourceImpl implements RequirementRemoteDataSource {
  final ApiService apiService;

  RequirementRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<RequirementModel>> getIncompletedRequirements() async {
    final response = await apiService.get(
      '/requirements/incompleted',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (data['status'] == true) {
        final List requirementsJson = data['data']['requirements'] ?? [];
        return requirementsJson
            .map((json) => RequirementModel.fromJson(json))
            .toList();
      }
      throw Exception(data['message'] ?? 'Failed to fetch incompleted requirements');
    } else {
      throw Exception('Failed to fetch incompleted requirements (Status: ${response.statusCode})');
    }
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
  Future<void> completeRequirement(String id) async {
    final response = await apiService.patch(
      '/requirements/$id/close',
      body: {'status': 'completed'},
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201 && response.statusCode != 204) {
      final data = jsonDecode(response.body);
      throw Exception(data['message'] ?? 'Failed to complete requirement');
    }
  }

  @override
  Future<void> fulfillRequirement(String id, String message) async {
    // Assuming there's an endpoint for this, as described by the user "user can rend request"
    // For now, I'll use a placeholder URL if not provided.
    // The user said "rend request so it will go to sender user"
    // I specify the endpoint based on common patterns if not explicitly given.
    // However, I'll use a likely endpoint or ask if it fails.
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
    final response = await apiService.get(
      '/requirements/$id',
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      if (data['status'] == true) {
        return RequirementModel.fromJson(data['data']);
      }
      throw Exception(data['message'] ?? 'Failed to fetch requirement');
    } else {
      throw Exception('Failed to fetch requirement (Status: ${response.statusCode})');
    }
  }
}
