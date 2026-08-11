import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/services/api_service.dart';
import '../models/milestone_model.dart';

abstract class MilestoneRemoteDataSource {
  Future<LatestMilestoneModel> getLatestMilestone(
    String userId, {
    bool forceRefresh = false,
  });
  Future<List<MilestoneItemModel>> getMilestoneHistory(
    String userId, {
    bool forceRefresh = false,
  });
}

class MilestoneRemoteDataSourceImpl implements MilestoneRemoteDataSource {
  final ApiService _apiService;

  static final Map<String, LatestMilestoneModel> _cachedLatestMap = {};
  static final Map<String, List<MilestoneItemModel>> _cachedHistoryMap = {};

  static void clearCache() {
    _cachedLatestMap.clear();
    _cachedHistoryMap.clear();
  }

  MilestoneRemoteDataSourceImpl({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  @override
  Future<LatestMilestoneModel> getLatestMilestone(
    String userId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedLatestMap.containsKey(userId)) {
      return _cachedLatestMap[userId]!;
    }

    final response = await _apiService.get(
      ApiEndpoints.latestMilestone(userId),
      requiresAuth: true,
    );

    if (response.statusCode == 200 || response.statusCode == 201) {
      final jsonBody = jsonDecode(response.body);
      if (jsonBody is Map<String, dynamic> && jsonBody['data'] != null) {
        final model = LatestMilestoneModel.fromJson(
          jsonBody['data'] as Map<String, dynamic>,
        );
        _cachedLatestMap[userId] = model;
        return model;
      }
      throw Exception('Invalid data format for latest milestone');
    } else {
      throw Exception(
        'Failed to fetch latest milestone (${response.statusCode})',
      );
    }
  }

  @override
  Future<List<MilestoneItemModel>> getMilestoneHistory(
    String userId, {
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh && _cachedHistoryMap.containsKey(userId)) {
      return _cachedHistoryMap[userId]!;
    }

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

      final list = dataList
          .whereType<Map<String, dynamic>>()
          .map((item) => MilestoneItemModel.fromJson(item))
          .toList();
      _cachedHistoryMap[userId] = list;
      return list;
    } else {
      throw Exception(
        'Failed to fetch milestone history (${response.statusCode})',
      );
    }
  }
}
