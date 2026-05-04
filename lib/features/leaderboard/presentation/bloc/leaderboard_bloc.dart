import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/leaderboard/domain/usecases/get_coin_leaderboard_usecase.dart';
import 'leaderboard_event.dart';
import 'leaderboard_state.dart';

class LeaderboardBloc extends Bloc<LeaderboardEvent, LeaderboardState> {
  final GetCoinLeaderboardUseCase getCoinLeaderboardUseCase;

  LeaderboardBloc({required this.getCoinLeaderboardUseCase}) : super(LeaderboardInitial()) {
    on<FetchCoinLeaderboard>((event, emit) async {
      emit(LeaderboardLoading());
      try {
        final members = await getCoinLeaderboardUseCase();
        emit(LeaderboardLoaded(members: members));
      } catch (e) {
        emit(LeaderboardError(message: e.toString()));
      }
    });
  }
}
