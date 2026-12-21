import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/get_planner_goals_usecase.dart';
import 'planner_goals_event.dart';
import 'planner_goals_state.dart';

class PlannerGoalsBloc extends Bloc<PlannerGoalsEvent, PlannerGoalsState> {
  final GetPlannerGoalsUseCase getGoals;

  PlannerGoalsBloc({required this.getGoals})
    : super(const PlannerGoalsState()) {
    on<PlannerGoalsRequested>(_onRequested);
    on<PlannerGoalsLoadMoreRequested>(_onLoadMore);
  }

  Future<void> _onRequested(
    PlannerGoalsRequested event,
    Emitter<PlannerGoalsState> emit,
  ) async {
    final filter = event.filter ?? state.filter;
    final keep =
        event.refresh && state.goals.isNotEmpty && filter == state.filter;
    emit(
      keep
          ? state.copyWith(isRefreshing: true)
          : state.copyWith(
              status: PlannerGoalsStatus.loading,
              filter: filter,
              goals: const [],
            ),
    );
    try {
      final result = await getGoals(filter: filter);
      emit(
        state.copyWith(
          status: PlannerGoalsStatus.success,
          goals: result.items,
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      if (keep) {
        emit(state.copyWith(actionError: message));
        emit(state.copyWith());
      } else {
        emit(
          state.copyWith(
            status: PlannerGoalsStatus.failure,
            errorMessage: message,
          ),
        );
      }
    }
  }

  Future<void> _onLoadMore(
    PlannerGoalsLoadMoreRequested event,
    Emitter<PlannerGoalsState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final result = await getGoals(filter: state.filter, page: state.page + 1);
      emit(
        state.copyWith(
          goals: [...state.goals, ...result.items],
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } catch (e, st) {
      emit(state.copyWith(isLoadingMore: false));
      emit(
        state.copyWith(actionError: AppErrorHandler.getDisplayMessage(e, st)),
      );
      emit(state.copyWith());
    }
  }
}
