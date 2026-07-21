import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import '../models/milestone_model.dart';

abstract class MilestoneRemoteDataSource {
  Future<LatestMilestoneModel> getLatestMilestone(String userId);
  Future<List<MilestoneItemModel>> getMilestoneHistory(String userId);
}

class MilestoneRemoteDataSourceImpl implements MilestoneRemoteDataSource {
  final ApiService _apiService;

  MilestoneRemoteDataSourceImpl({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  @override
  Future<LatestMilestoneModel> getLatestMilestone(String userId) async {
    final response = await _apiService.get(
      ApiEndpoints.latestMilestone(userId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic> && jsonBody['data'] != null) {
        return LatestMilestoneModel.fromJson(
          jsonBody['data'] as Map<String, dynamic>,
        );
      }
      throw Exception('Invalid data format for latest milestone');
    } else {
      throw Exception(
        'Failed to fetch latest milestone (${response.statusCode})',
      );
    }
  }

  @override
  Future<List<MilestoneItemModel>> getMilestoneHistory(String userId) async {
    final response = await _apiService.get(
      ApiEndpoints.milestoneHistory(userId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      List<dynamic> dataList = [];
      if (jsonBody is Map<String, dynamic> && jsonBody['data'] is List) {
        dataList = jsonBody['data'] as List<dynamic>;
      } else if (jsonBody is List) {
        dataList = jsonBody;
      }

      return dataList
          .whereType<Map<String, dynamic>>()
          .map((item) => MilestoneItemModel.fromJson(item))
          .toList();
    } else {
      throw Exception(
        'Failed to fetch milestone history (${response.statusCode})',
      );
    }
  }
}
