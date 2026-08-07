import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/domain/repositories/leaderboard_repository.dart';
import 'package:unity/features/leaderboard/domain/usecases/get_coin_leaderboard_usecase.dart';
import 'leaderboard_event.dart';
import 'leaderboard_state.dart';

class LeaderboardBloc extends Bloc<LeaderboardEvent, LeaderboardState> {
  final GetCoinLeaderboardUseCase getCoinLeaderboardUseCase;
  final LeaderboardRepository leaderboardRepository;

  LeaderboardBloc({
    required this.getCoinLeaderboardUseCase,
    required this.leaderboardRepository,
  }) : super(LeaderboardInitial()) {
    on<FetchCoinLeaderboard>(_onFetchCoinLeaderboard);
  }

  Future<void> _onFetchCoinLeaderboard(
    FetchCoinLeaderboard event,
    Emitter<LeaderboardState> emit,
  ) async {
    final bool hasInMemoryData =
        state is LeaderboardLoaded && (state as LeaderboardLoaded).members.isNotEmpty;

    if (!hasInMemoryData) {
      final cachedMembers = await leaderboardRepository.getCachedCoinLeaderboard();
      if (cachedMembers.isNotEmpty) {
        emit(LeaderboardLoaded(members: cachedMembers));
      } else if (!event.isSilent) {
        emit(LeaderboardLoading());
      }
    }

    try {
      final members = await getCoinLeaderboardUseCase();
      emit(LeaderboardLoaded(members: members));
    } catch (e) {
      if (state is! LeaderboardLoaded) {
        emit(LeaderboardError(message: e.toString()));
      }
    }
  }
}
