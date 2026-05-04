import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/features/leaderboard/domain/repositories/leaderboard_repository.dart';

class GetCoinLeaderboardUseCase {
  final LeaderboardRepository repository;

  GetCoinLeaderboardUseCase({required this.repository});

  Future<List<LeaderboardMember>> call() async {
    return await repository.getCoinLeaderboard();
  }
}
