import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';
import '../../domain/entities/save_planner_task_params.dart';
import '../../domain/usecases/create_planner_task_usecase.dart';
import '../../domain/usecases/reschedule_planner_task_usecase.dart';
import '../../domain/usecases/snooze_planner_task_usecase.dart';
import 'planner_tasks_event.dart';
import 'planner_tasks_state.dart';

/// Quick actions on the Tasks list: snooze, reschedule and quick add, plus
/// the helpers every task change uses.
mixin PlannerTaskMutations on Bloc<PlannerTasksEvent, PlannerTasksState> {
  CreatePlannerTaskUseCase get createTask;
  SnoozePlannerTaskUseCase get snoozeTask;
  ReschedulePlannerTaskUseCase get rescheduleTask;

  void registerMutations() {
    on<PlannerTaskSnoozed>(
      (e, emit) => replaceWith(emit, () => snoozeTask(e.taskId)),
    );
    on<PlannerTaskRescheduled>(
      (e, emit) => replaceWith(
        emit,
        () => rescheduleTask(e.taskId, e.dueAt, isAllDay: e.isAllDay),
      ),
    );
    on<PlannerTaskQuickAdded>(_onQuickAdded);
  }

  Future<void> replaceWith(
    Emitter<PlannerTasksState> emit,
    Future<PlannerTaskEntity> Function() action,
  ) async {
    try {
      final updated = await action();
      emit(
        state.copyWith(tasks: applyUpdate(updated), changes: state.changes + 1),
      );
    } catch (e, st) {
      emitActionError(emit, AppErrorHandler.getDisplayMessage(e, st));
    }
  }

  Future<void> _onQuickAdded(
    PlannerTaskQuickAdded event,
    Emitter<PlannerTasksState> emit,
  ) async {
    final title = event.title.trim();
    if (title.isEmpty) return;
    try {
      await createTask(SavePlannerTaskParams(title: title));
      add(const PlannerTasksRequested(refresh: true));
    } catch (e, st) {
      emitActionError(emit, AppErrorHandler.getDisplayMessage(e, st));
    }
  }

  /// Replaces the task in place, or drops it when it no longer belongs to
  /// the active filter (for example a completed task on the Open filter).
  List<PlannerTaskEntity> applyUpdate(PlannerTaskEntity updated) {
    final belongs = switch (state.filter) {
      PlannerTaskFilter.open => updated.isOpen,
      PlannerTaskFilter.completed =>
        updated.status == PlannerTaskStatus.completed,
      PlannerTaskFilter.all => true,
    };
    return [
      for (final t in state.tasks)
        if (t.id != updated.id) t else if (belongs) updated,
    ];
  }

  void emitActionError(Emitter<PlannerTasksState> emit, String message) {
    emit(state.copyWith(actionError: message));
    emit(state.copyWith());
  }
}
