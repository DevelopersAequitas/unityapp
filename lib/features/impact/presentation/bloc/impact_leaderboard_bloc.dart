import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/impact/domain/repositories/impact_repository.dart';
import 'package:unity/features/impact/domain/usecases/get_impact_leaderboard_usecase.dart';
import 'impact_leaderboard_event.dart';
import 'impact_leaderboard_state.dart';

class ImpactLeaderboardBloc extends Bloc<ImpactLeaderboardEvent, ImpactLeaderboardState> {
  final GetImpactLeaderboardUseCase getImpactLeaderboardUseCase;
  final ImpactRepository impactRepository;

  ImpactLeaderboardBloc({
    required this.getImpactLeaderboardUseCase,
    required this.impactRepository,
  }) : super(ImpactLeaderboardInitial()) {
    on<FetchImpactLeaderboard>(_onFetchImpactLeaderboard);
  }

  Future<void> _onFetchImpactLeaderboard(
    FetchImpactLeaderboard event,
    Emitter<ImpactLeaderboardState> emit,
  ) async {
    final bool hasInMemoryData =
        state is ImpactLeaderboardLoaded && (state as ImpactLeaderboardLoaded).members.isNotEmpty;

    if (!hasInMemoryData) {
      final cachedMembers = await impactRepository.getCachedImpactLeaderboard();
      if (cachedMembers.isNotEmpty) {
        emit(ImpactLeaderboardLoaded(cachedMembers));
      } else if (!event.isSilent) {
        emit(ImpactLeaderboardLoading());
      }
    }

    try {
      final members = await getImpactLeaderboardUseCase();
      emit(ImpactLeaderboardLoaded(members));
    } catch (e) {
      if (state is! ImpactLeaderboardLoaded) {
        emit(ImpactLeaderboardError(e.toString()));
      }
    }
  }
}
