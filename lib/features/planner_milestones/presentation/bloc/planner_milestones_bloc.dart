import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/get_planner_milestones_usecase.dart';
import 'planner_milestones_event.dart';
import 'planner_milestones_state.dart';

class PlannerMilestonesBloc
    extends Bloc<PlannerMilestonesEvent, PlannerMilestonesState> {
  final GetPlannerMilestonesUseCase getMilestones;

  PlannerMilestonesBloc({required this.getMilestones})
    : super(const PlannerMilestonesState()) {
    on<PlannerMilestonesRequested>(_onRequested);
    on<PlannerMilestonesLoadMoreRequested>(_onLoadMore);
  }

  Future<void> _onRequested(
    PlannerMilestonesRequested event,
    Emitter<PlannerMilestonesState> emit,
  ) async {
    final view = event.view ?? state.view;
    final keep = event.refresh && state.items.isNotEmpty && view == state.view;
    emit(
      keep
          ? state.copyWith(isRefreshing: true)
          : state.copyWith(
              status: PlannerMilestonesStatus.loading,
              view: view,
              items: const [],
            ),
    );
    try {
      final result = await getMilestones(view: view);
      emit(
        state.copyWith(
          status: PlannerMilestonesStatus.success,
          items: result.items,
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
            status: PlannerMilestonesStatus.failure,
            errorMessage: message,
          ),
        );
      }
    }
  }

  Future<void> _onLoadMore(
    PlannerMilestonesLoadMoreRequested event,
    Emitter<PlannerMilestonesState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final result = await getMilestones(
        view: state.view,
        page: state.page + 1,
      );
      emit(
        state.copyWith(
          items: [...state.items, ...result.items],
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
