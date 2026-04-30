import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';

abstract class LeaderboardState {}

class LeaderboardInitial extends LeaderboardState {}

class LeaderboardLoading extends LeaderboardState {}

class LeaderboardLoaded extends LeaderboardState {
  final List<LeaderboardMember> members;
  LeaderboardLoaded({required this.members});
}

class LeaderboardError extends LeaderboardState {
  final String message;
  LeaderboardError({required this.message});
}
