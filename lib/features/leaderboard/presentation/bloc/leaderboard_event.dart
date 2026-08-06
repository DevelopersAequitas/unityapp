abstract class LeaderboardEvent {}

class FetchCoinLeaderboard extends LeaderboardEvent {
  final bool isSilent;
  FetchCoinLeaderboard({this.isSilent = false});
}
