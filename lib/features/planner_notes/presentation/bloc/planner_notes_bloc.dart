import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/get_planner_notes_usecase.dart';
import 'planner_notes_event.dart';
import 'planner_notes_state.dart';

class PlannerNotesBloc extends Bloc<PlannerNotesEvent, PlannerNotesState> {
  final GetPlannerNotesUseCase getNotes;

  PlannerNotesBloc({required this.getNotes})
    : super(const PlannerNotesState()) {
    on<PlannerNotesRequested>(_onRequested);
    on<PlannerNotesLoadMoreRequested>(_onLoadMore);
  }

  Future<void> _onRequested(
    PlannerNotesRequested event,
    Emitter<PlannerNotesState> emit,
  ) async {
    final filter = event.filter ?? state.filter;
    final query = event.query ?? state.query;
    final keepList = event.refresh && state.notes.isNotEmpty;
    if (keepList) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.copyWith(
          status: PlannerNotesStatus.loading,
          filter: filter,
          query: query,
          notes: const [],
        ),
      );
    }
    try {
      final result = await getNotes(filter: filter, query: query);
      emit(
        state.copyWith(
          status: PlannerNotesStatus.success,
          filter: filter,
          query: query,
          notes: result.items,
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      if (keepList) {
        _emitActionError(emit, message);
      } else {
        emit(
          state.copyWith(
            status: PlannerNotesStatus.failure,
            errorMessage: message,
          ),
        );
      }
    }
  }

  Future<void> _onLoadMore(
    PlannerNotesLoadMoreRequested event,
    Emitter<PlannerNotesState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final result = await getNotes(
        filter: state.filter,
        query: state.query,
        page: state.page + 1,
      );
      emit(
        state.copyWith(
          notes: [...state.notes, ...result.items],
          page: result.page,
          hasMore: result.hasMore,
        ),
      );
    } catch (e, st) {
      emit(state.copyWith(isLoadingMore: false));
      _emitActionError(emit, AppErrorHandler.getDisplayMessage(e, st));
    }
  }

  void _emitActionError(Emitter<PlannerNotesState> emit, String message) {
    emit(state.copyWith(actionError: message));
    emit(state.copyWith());
  }
}
