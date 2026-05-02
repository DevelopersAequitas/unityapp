import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_leaderboard_usecase.dart';
import 'impact_leaderboard_event.dart';
import 'impact_leaderboard_state.dart';

class ImpactLeaderboardBloc extends Bloc<ImpactLeaderboardEvent, ImpactLeaderboardState> {
  final GetImpactLeaderboardUseCase getImpactLeaderboardUseCase;

  ImpactLeaderboardBloc({required this.getImpactLeaderboardUseCase}) : super(ImpactLeaderboardInitial()) {
    on<FetchImpactLeaderboard>((event, emit) async {
      emit(ImpactLeaderboardLoading());
      try {
        final members = await getImpactLeaderboardUseCase();
        emit(ImpactLeaderboardLoaded(members));
      } catch (e) {
        emit(ImpactLeaderboardError(e.toString()));
      }
    });
  }
}
