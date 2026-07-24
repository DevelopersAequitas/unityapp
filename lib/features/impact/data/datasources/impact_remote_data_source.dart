import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/impact/data/models/impact_member_model.dart';
import 'package:unity/features/impact/data/models/impact_history_model.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/features/impact/data/models/last_month_activity_model.dart';
import 'package:unity/features/impact/data/models/my_impacts_response_model.dart';
import 'package:unity/services/api_service.dart';

abstract class ImpactRemoteDataSource {
  Future<List<ImpactMemberModel>> getImpactLeaderboard();
  Future<List<ImpactHistoryModel>> getImpactHistory();
  Future<ImpactScriptModel> getMonthlyImpactScript();
  Future<LastMonthActivityModel> getLastMonthActivity();
  Future<List<String>> fetchImpactActions();
  Future<MyImpactsResponseModel> fetchMyImpacts({required int page});
  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  });
}

class ImpactRemoteDataSourceImpl implements ImpactRemoteDataSource {
  final ApiService apiService;

  ImpactRemoteDataSourceImpl(this.apiService);

  @override
  Future<List<ImpactMemberModel>> getImpactLeaderboard() async {
    final response = await apiService.get(ApiEndpoints.impactLeaderboard);
    
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List<dynamic> membersJson = decoded['data']?['members'] ?? [];
      return membersJson.map((json) => ImpactMemberModel.fromJson(json)).toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<List<ImpactHistoryModel>> getImpactHistory() async {
    final response = await apiService.get(ApiEndpoints.impactHistory);
    
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List<dynamic> itemsJson = decoded['data']?['items'] ?? [];
      return itemsJson.map((json) => ImpactHistoryModel.fromJson(json)).toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<ImpactScriptModel> getMonthlyImpactScript() async {
    final response = await apiService.get(ApiEndpoints.monthlyImpactScript);
    
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return ImpactScriptModel.fromJson(decoded);
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<LastMonthActivityModel> getLastMonthActivity() async {
    final response = await apiService.get(
      ApiEndpoints.lastMonthActivity,
      requiresAuth: true,
    );
    
    debugPrint('****************************************************');
    debugPrint('[LAST MONTH ACTIVITY API] Status Code: ${response.statusCode}');
    debugPrint('[LAST MONTH ACTIVITY API] Response Body:\n${response.body}');
    debugPrint('****************************************************');
    
    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      return LastMonthActivityModel.fromJson(decoded);
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<List<String>> fetchImpactActions() async {
    // Note: We use the endpoint from ApiEndpoints to follow Rule 13
    final response = await apiService.get(
      ApiEndpoints.impactActions,
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) return const <String>[];

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) return const <String>[];

    final actions = data['actions'];
    if (actions is! List) return const <String>[];

    return actions
        .map((e) => e?.toString() ?? '')
        .where((s) => s.trim().isNotEmpty)
        .toList();
  }

  @override
  Future<MyImpactsResponseModel> fetchMyImpacts({required int page}) async {
    final response = await apiService.get(
      '${ApiEndpoints.myImpacts}?page=$page',
      requiresAuth: true,
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Invalid response format');
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw Exception('Invalid data format');
    }

    return MyImpactsResponseModel.fromJson(data);
  }

  @override
  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  }) async {
    final response = await apiService.post(
      ApiEndpoints.submitImpact,
      requiresAuth: true,
      body: <String, dynamic>{
        'date': dateIso,
        'action': action,
        'impacted_peer_id': impactedPeerId,
        'story_to_share': (storyToShare ?? '').trim().isEmpty
            ? null
            : storyToShare!.trim(),
        'additional_remarks': (additionalRemarks ?? '').trim().isEmpty
            ? null
            : additionalRemarks!.trim(),
      },
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw Exception(apiService.extractErrorMessage(response));
    }

    final decoded = jsonDecode(response.body);
    if (decoded is Map<String, dynamic>) return decoded;
    return <String, dynamic>{'success': true, 'data': decoded};
  }
}
