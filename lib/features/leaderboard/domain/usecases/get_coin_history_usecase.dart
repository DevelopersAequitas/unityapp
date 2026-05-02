import 'package:unity/features/leaderboard/domain/entities/coin_history.dart';
import 'package:unity/features/leaderboard/domain/repositories/leaderboard_repository.dart';

class GetCoinHistoryUseCase {
  final LeaderboardRepository repository;

  GetCoinHistoryUseCase({required this.repository});

  Future<List<CoinHistory>> call() async {
    return await repository.getCoinHistory();
  }
}
