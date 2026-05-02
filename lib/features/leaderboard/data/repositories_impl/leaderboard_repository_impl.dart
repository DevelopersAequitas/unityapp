import 'package:unity/features/leaderboard/data/datasources/leaderboard_remote_data_source.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';
import 'package:unity/features/leaderboard/domain/repositories/leaderboard_repository.dart';

class LeaderboardRepositoryImpl implements LeaderboardRepository {
  final LeaderboardRemoteDataSource remoteDataSource;

  LeaderboardRepositoryImpl({required this.remoteDataSource});

  @override
  Future<List<LeaderboardMember>> getCoinLeaderboard() async {
    final response = await remoteDataSource.getCoinLeaderboard();
    return response.members;
  }

  @override
  Future<List<CoinHistory>> getCoinHistory() async {
    return await remoteDataSource.getCoinHistory();
  }
}
