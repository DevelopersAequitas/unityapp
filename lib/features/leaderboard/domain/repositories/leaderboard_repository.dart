import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';

abstract class LeaderboardRepository {
  Future<List<LeaderboardMember>> getCoinLeaderboard();
  Future<List<LeaderboardMember>> getCachedCoinLeaderboard();
  Future<void> cacheCoinLeaderboard(List<LeaderboardMember> members);
  Future<List<CoinHistory>> getCoinHistory();
}
