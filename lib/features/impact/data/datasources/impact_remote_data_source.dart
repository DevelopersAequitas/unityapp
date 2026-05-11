import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/impact/data/models/impact_member_model.dart';
import 'package:unity/features/impact/data/models/impact_history_model.dart';
import 'package:unity/features/impact/data/models/impact_script_model.dart';
import 'package:unity/services/api_service.dart';

abstract class ImpactRemoteDataSource {
  Future<List<ImpactMemberModel>> getImpactLeaderboard();
  Future<List<ImpactHistoryModel>> getImpactHistory();
  Future<ImpactScriptModel> getMonthlyImpactScript();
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
}
