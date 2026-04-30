import 'dart:convert';
import 'package:unity/features/leaderboard/data/models/leaderboard_response_model.dart';
import 'package:unity/services/api_service.dart';

abstract class LeaderboardRemoteDataSource {
  Future<LeaderboardResponseModel> getCoinLeaderboard();
}

class LeaderboardRemoteDataSourceImpl implements LeaderboardRemoteDataSource {
  final ApiService apiService;

  LeaderboardRemoteDataSourceImpl({required this.apiService});

  @override
  Future<LeaderboardResponseModel> getCoinLeaderboard() async {
    final response = await apiService.get('/leaderboards/coins');
    
    if (response.statusCode == 200) {
      return LeaderboardResponseModel.fromJson(jsonDecode(response.body));
    } else {
      throw Exception(apiService.extractErrorMessage(response));
    }
  }
}
