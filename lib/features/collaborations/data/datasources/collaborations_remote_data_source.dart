import 'dart:convert';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../services/api_service.dart';
import '../models/industry_model.dart';
import '../models/collaboration_type_model.dart';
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
}
