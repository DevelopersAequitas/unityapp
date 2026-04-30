import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';

abstract class LeaderboardRepository {
  Future<List<LeaderboardMember>> getCoinLeaderboard();
}
