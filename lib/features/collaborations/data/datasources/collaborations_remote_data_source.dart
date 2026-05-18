import 'dart:convert';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../services/api_service.dart';
import '../models/industry_model.dart';
import '../models/collaboration_type_model.dart';
import '../models/collaboration_model.dart';
import '../../domain/entities/collaboration_params.dart';

class CollaborationsRemoteDataSource {
  final ApiService _apiService;

  CollaborationsRemoteDataSource(this._apiService);

  Future<List<IndustryParentModel>> getIndustriesTree() async {
    final response = await _apiService.get(ApiEndpoints.industriesTree);
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final root = data is Map<String, dynamic> ? data['data'] : data;
      if (root is List) {
        return root.map((e) => IndustryParentModel.fromJson(e)).toList();
      }
      return [];
    } else {
      throw Exception(_apiService.extractErrorMessage(response));
    }
  }

  Future<List<CollaborationTypeModel>> getCollaborationTypes() async {
    final response = await _apiService.get(
      ApiEndpoints.collaborationTypes,
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final root = data is Map<String, dynamic> ? data['data'] : data;
      if (root is List) {
        return root.map((e) => CollaborationTypeModel.fromJson(e)).toList();
      }
      return [];
    } else {
      throw Exception(_apiService.extractErrorMessage(response));
    }
  }

  Future<void> submitCollaboration(CollaborationParams params) async {
    final response = await _apiService.post(
      ApiEndpoints.collaborations,
      body: params.toJson(),
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_apiService.extractErrorMessage(response));
    }
  }

  Future<List<CollaborationModel>> getCollaborationHistory() async {
    final response = await _apiService.get(
      ApiEndpoints.collaborationHistory,
      requiresAuth: true,
    );
    if (response.statusCode == 200 || response.statusCode == 201) {
      final data = jsonDecode(response.body);
      final List<CollaborationModel> result = [];

      if (data['data'] != null && data['data'] is Map) {
        final Map<String, dynamic> dataMap = data['data'];
        final incomplete = dataMap['incomplete'] as List?;
        // final completed = dataMap['completed'] as List?;

        if (incomplete != null) {
          result.addAll(incomplete.map((e) => CollaborationModel.fromJson(e)));
        }
        // if (completed != null) {
        //   result.addAll(completed.map((e) => CollaborationModel.fromJson(e)));
        // }
      } else if (data['data'] != null && data['data'] is List) {
        final list = data['data'] as List;
        result.addAll(list.map((e) => CollaborationModel.fromJson(e)));
      }

      return result;
    } else {
      throw Exception(_apiService.extractErrorMessage(response));
    }
  }

  Future<void> acceptCollaboration(String collaborationId) async {
    final response = await _apiService.patch(
      ApiEndpoints.acceptCollaboration(collaborationId),
      requiresAuth: true,
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(_apiService.extractErrorMessage(response));
    }
  }
}
