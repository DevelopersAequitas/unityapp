import 'dart:convert';
import 'package:unity/core/constants/api_endpoints.dart';
import 'package:unity/features/leaderboard/data/models/leaderboard_response_model.dart';
import 'package:unity/features/leaderboard/data/models/coin_history_model.dart';
import 'package:unity/services/api_service.dart';

abstract class LeaderboardRemoteDataSource {
  Future<LeaderboardResponseModel> getCoinLeaderboard();
  Future<List<CoinHistoryModel>> getCoinHistory();
}

class LeaderboardRemoteDataSourceImpl implements LeaderboardRemoteDataSource {
  final ApiService apiService;

  LeaderboardRemoteDataSourceImpl({required this.apiService});

  @override
  Future<LeaderboardResponseModel> getCoinLeaderboard() async {
    final response = await apiService.get(ApiEndpoints.coinLeaderboard);

    if (response.statusCode == 200) {
      return LeaderboardResponseModel.fromJson(jsonDecode(response.body));
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }

  @override
  Future<List<CoinHistoryModel>> getCoinHistory() async {
    final response = await apiService.get(ApiEndpoints.coinHistory);

    if (response.statusCode == 200) {
      final decoded = jsonDecode(response.body);
      final List<dynamic> data = (decoded['data'] is Map)
          ? (decoded['data']['items'] ?? [])
          : (decoded['data'] ?? []);
      return data.map((json) => CoinHistoryModel.fromJson(json)).toList();
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
