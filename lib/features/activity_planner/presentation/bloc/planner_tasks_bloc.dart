import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/usecases/create_planner_task_usecase.dart';
import '../../domain/usecases/delete_planner_task_usecase.dart';
import '../../domain/usecases/reschedule_planner_task_usecase.dart';
import '../../domain/usecases/snooze_planner_task_usecase.dart';
import '../../domain/usecases/get_planner_tasks_usecase.dart';
import '../../domain/usecases/update_planner_task_status_usecase.dart';
import 'planner_task_mutations.dart';
import 'planner_tasks_event.dart';
import 'planner_tasks_state.dart';

class PlannerTasksBloc extends Bloc<PlannerTasksEvent, PlannerTasksState>
    with PlannerTaskMutations {
  final GetPlannerTasksUseCase getTasks;
  final UpdatePlannerTaskStatusUseCase updateTaskStatus;
  final DeletePlannerTaskUseCase deleteTask;
  @override
  final CreatePlannerTaskUseCase createTask;
  @override
  final SnoozePlannerTaskUseCase snoozeTask;
  @override
  final ReschedulePlannerTaskUseCase rescheduleTask;

  PlannerTasksBloc({
    required this.getTasks,
    required this.updateTaskStatus,
    required this.deleteTask,
    required this.createTask,
    required this.snoozeTask,
    required this.rescheduleTask,
  }) : super(const PlannerTasksState()) {
    on<PlannerTasksRequested>(_onRequested);
    on<PlannerTasksLoadMoreRequested>(_onLoadMore);
    on<PlannerTaskStatusChanged>(_onStatusChanged);
    on<PlannerTaskDeleted>(_onDeleted);
    registerMutations();
  }

  Future<void> _onRequested(
    PlannerTasksRequested event,
    Emitter<PlannerTasksState> emit,
  ) async {
    final filter = event.filter ?? state.filter;
    final keepList = event.refresh && state.tasks.isNotEmpty;
    if (keepList) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(
        state.copyWith(
          status: PlannerTasksStatus.loading,
          filter: filter,
          tasks: const [],
        ),
      );
    }
    try {
      final result = await getTasks(filter: filter);
      emit(
        state.copyWith(
          status: PlannerTasksStatus.success,
          filter: filter,
          tasks: result.items,
          page: result.page,
          hasMore: result.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      if (keepList) {
        emitActionError(emit, message);
      } else {
        emit(
          state.copyWith(
            status: PlannerTasksStatus.failure,
            errorMessage: message,
          ),
        );
      }
    }
  }

  Future<void> _onLoadMore(
    PlannerTasksLoadMoreRequested event,
    Emitter<PlannerTasksState> emit,
  ) async {
    if (!state.hasMore || state.isLoadingMore) return;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final result = await getTasks(filter: state.filter, page: state.page + 1);
      emit(
        state.copyWith(
          tasks: [...state.tasks, ...result.items],
          page: result.page,
          hasMore: result.hasMore,
          isLoadingMore: false,
        ),
      );
    } catch (e, st) {
      emit(state.copyWith(isLoadingMore: false));
      emitActionError(emit, AppErrorHandler.getDisplayMessage(e, st));
    }
  }

  Future<void> _onStatusChanged(
    PlannerTaskStatusChanged event,
    Emitter<PlannerTasksState> emit,
  ) async {
    try {
      final updated = await updateTaskStatus(event.taskId, event.status);
      emit(
        state.copyWith(tasks: applyUpdate(updated), changes: state.changes + 1),
      );
      // Finishing a repeating task makes the server create the next one.
      final repeats = updated.details.repeat != null;
      if (repeats && event.status == PlannerTaskStatus.completed) {
        add(const PlannerTasksRequested(refresh: true));
      }
    } catch (e, st) {
      emitActionError(emit, AppErrorHandler.getDisplayMessage(e, st));
      // Bring back a task the list already showed as finished.
      add(const PlannerTasksRequested(refresh: true));
    }
  }

  Future<void> _onDeleted(
    PlannerTaskDeleted event,
    Emitter<PlannerTasksState> emit,
  ) async {
    try {
      await deleteTask(event.taskId);
      emit(
        state.copyWith(
          tasks: state.tasks.where((t) => t.id != event.taskId).toList(),
          changes: state.changes + 1,
        ),
      );
    } catch (e, st) {
      emitActionError(emit, AppErrorHandler.getDisplayMessage(e, st));
    }
  }
}
