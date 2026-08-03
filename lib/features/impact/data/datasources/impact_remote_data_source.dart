import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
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
    final endpoints = [
      ApiEndpoints.monthlyImpactScript,
      '/peer-monthly-impact-script',
      '/api/v1/peer-monthly-impact-script',
      '/v1/peer-monthly-impact-script',
      '/gratitude-script',
      '/profile/gratitude-script',
      '/api/v1/profile/gratitude-script',
    ];

    http.Response? lastResponse;
    for (final ep in endpoints) {
      try {
        final response = await apiService.get(ep, requiresAuth: true);
        debugPrint('****************************************************');
        debugPrint('[MONTHLY IMPACT SCRIPT API ($ep)] Status Code: ${response.statusCode}');
        debugPrint('[MONTHLY IMPA CT SCRIPT API ($ep)] Response Body:\n${response.body}');
        debugPrint('****************************************************');

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            return ImpactScriptModel.fromJson(decoded);
          }
        }
        lastResponse = response;
      } catch (e) {
        debugPrint('[MONTHLY IMPACT SCRIPT API ($ep)] Exception: $e');
      }
    }

    if (lastResponse != null) {
      throw Exception(apiService.extractErrorMessage(lastResponse));
    }
    throw Exception('Failed to fetch gratitude script.');
  }

  @override
  Future<LastMonthActivityModel> getLastMonthActivity() async {
    final endpoints = [
      ApiEndpoints.lastMonthActivity,
      '/profile/last-month-activity',
      '/api/v1/profile/last-month-activity',
      '/v1/profile/last-month-activity',
    ];

    http.Response? lastResponse;
    for (final ep in endpoints) {
      try {
        final response = await apiService.get(ep, requiresAuth: true);
        debugPrint('****************************************************');
        debugPrint('[LAST MONTH ACTIVITY API ($ep)] Status Code: ${response.statusCode}');
        debugPrint('[LAST MONTH ACTIVITY API ($ep)] Response Body:\n${response.body}');
        debugPrint('****************************************************');

        if (response.statusCode == 200) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            return LastMonthActivityModel.fromJson(decoded);
          }
        }
        lastResponse = response;
      } catch (e) {
        debugPrint('[LAST MONTH ACTIVITY API ($ep)] Exception: $e');
      }
    }

    if (lastResponse != null) {
      throw Exception(apiService.extractErrorMessage(lastResponse));
    }
    throw Exception('Failed to fetch last month activity.');
  }

  @override
  Future<List<String>> fetchImpactActions() async {
    final endpoints = [
      ApiEndpoints.impactActions,
      '/impacts/actions',
      '/life-impacts/actions',
    ];

    http.Response? lastResponse;
    for (final ep in endpoints) {
      try {
        final response = await apiService.get(ep, requiresAuth: true);
        if (response.statusCode == 200 || response.statusCode == 201) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final data = decoded['data'];
            if (data is Map<String, dynamic>) {
              final actions = data['actions'];
              if (actions is List) {
                return actions
                    .map((e) => e?.toString() ?? '')
                    .where((s) => s.trim().isNotEmpty)
                    .toList();
              }
            } else if (decoded['actions'] is List) {
              final actions = decoded['actions'] as List;
              return actions
                  .map((e) => e?.toString() ?? '')
                  .where((s) => s.trim().isNotEmpty)
                  .toList();
            }
          }
        }
        lastResponse = response;
      } catch (_) {}
    }

    if (lastResponse != null && lastResponse.statusCode != 404) {
      throw Exception(apiService.extractErrorMessage(lastResponse));
    }
    return const <String>[];
  }

  @override
  Future<MyImpactsResponseModel> fetchMyImpacts({required int page}) async {
    final endpoints = [
      '${ApiEndpoints.myImpacts}?page=$page',
      '/impacts/my?page=$page',
      '/life-impacts/my?page=$page',
      '/life-impact/history?page=$page',
      '/impacts/history?page=$page',
    ];

    http.Response? lastResponse;
    for (final ep in endpoints) {
      try {
        final response = await apiService.get(ep, requiresAuth: true);
        if (response.statusCode == 200 || response.statusCode == 201) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) {
            final data = decoded['data'] ?? decoded;
            if (data is Map<String, dynamic>) {
              return MyImpactsResponseModel.fromJson(data);
            }
          }
        }
        lastResponse = response;
      } catch (_) {}
    }

    if (lastResponse != null) {
      final msg = apiService.extractErrorMessage(lastResponse);
      if (lastResponse.statusCode == 404 || msg.contains('could not be found')) {
        return const MyImpactsResponseModel(
          items: [],
          totalLifeImpacted: 0,
          pagination: {},
        );
      }
      throw Exception(msg);
    }
    return const MyImpactsResponseModel(
      items: [],
      totalLifeImpacted: 0,
      pagination: {},
    );
  }

  @override
  Future<Map<String, dynamic>> submitImpact({
    required String dateIso,
    required String action,
    required String impactedPeerId,
    String? storyToShare,
    String? additionalRemarks,
  }) async {
    final payload = <String, dynamic>{
      'date': dateIso,
      'action': action,
      'impacted_peer_id': impactedPeerId,
      'story_to_share': (storyToShare ?? '').trim().isEmpty
          ? null
          : storyToShare!.trim(),
      'additional_remarks': (additionalRemarks ?? '').trim().isEmpty
          ? null
          : additionalRemarks!.trim(),
    };

    final endpoints = [
      ApiEndpoints.submitImpact,
      '/impacts',
      '/life-impacts',
    ];

    http.Response? lastResponse;
    for (final ep in endpoints) {
      try {
        final response = await apiService.post(
          ep,
          requiresAuth: true,
          body: payload,
        );
        if (response.statusCode == 200 || response.statusCode == 201) {
          final decoded = jsonDecode(response.body);
          if (decoded is Map<String, dynamic>) return decoded;
          return <String, dynamic>{'success': true, 'data': decoded};
        }
        lastResponse = response;
      } catch (_) {}
    }

    if (lastResponse != null) {
      throw Exception(apiService.extractErrorMessage(lastResponse));
    }
    throw Exception('Failed to submit impact.');
  }
}
