import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/get_planner_today_usecase.dart';
import '../../domain/usecases/reschedule_planner_task_usecase.dart';
import '../../domain/usecases/snooze_planner_task_usecase.dart';
import '../../domain/usecases/update_planner_task_status_usecase.dart';
import 'planner_today_event.dart';
import 'planner_today_state.dart';

class PlannerTodayBloc extends Bloc<PlannerTodayEvent, PlannerTodayState> {
  final GetPlannerTodayUseCase getToday;
  final UpdatePlannerTaskStatusUseCase updateTaskStatus;
  final SnoozePlannerTaskUseCase snoozeTask;
  final ReschedulePlannerTaskUseCase rescheduleTask;

  PlannerTodayBloc({
    required this.getToday,
    required this.updateTaskStatus,
    required this.snoozeTask,
    required this.rescheduleTask,
  }) : super(const PlannerTodayState()) {
    on<PlannerTodayRequested>(_onRequested);
    on<PlannerTodayTaskStatusChanged>(_onStatusChanged);
    on<PlannerTodayTaskSnoozed>(
      (e, emit) => _then(emit, () => snoozeTask(e.taskId)),
    );
    on<PlannerTodayTaskRescheduled>(
      (e, emit) => _then(
        emit,
        () => rescheduleTask(e.taskId, e.dueAt, isAllDay: e.isAllDay),
      ),
    );
  }

  Future<void> _onRequested(
    PlannerTodayRequested event,
    Emitter<PlannerTodayState> emit,
  ) async {
    final hasData = state.today != null;
    if (event.refresh && hasData) {
      emit(state.copyWith(isRefreshing: true));
    } else {
      emit(state.copyWith(status: PlannerTodayStatus.loading));
    }
    try {
      final today = await getToday(DateTime.now());
      emit(state.copyWith(status: PlannerTodayStatus.success, today: today));
    } catch (e, st) {
      final message = AppErrorHandler.getDisplayMessage(e, st);
      if (hasData) {
        emit(state.copyWith(actionError: message));
        emit(state.copyWith());
      } else {
        emit(
          state.copyWith(
            status: PlannerTodayStatus.failure,
            errorMessage: message,
          ),
        );
      }
    }
  }

  Future<void> _then(
    Emitter<PlannerTodayState> emit,
    Future<Object?> Function() action,
  ) async {
    try {
      await action();
    } catch (e, st) {
      emit(
        state.copyWith(actionError: AppErrorHandler.getDisplayMessage(e, st)),
      );
      emit(state.copyWith());
      return;
    }
    emit(state.copyWith(changes: state.changes + 1));
    add(const PlannerTodayRequested(refresh: true));
  }

  Future<void> _onStatusChanged(
    PlannerTodayTaskStatusChanged event,
    Emitter<PlannerTodayState> emit,
  ) async {
    try {
      await updateTaskStatus(event.taskId, event.status);
    } catch (e, st) {
      emit(
        state.copyWith(actionError: AppErrorHandler.getDisplayMessage(e, st)),
      );
      emit(state.copyWith());
      // Bring back a task the list already showed as finished.
      add(const PlannerTodayRequested(refresh: true));
      return;
    }
    emit(state.copyWith(changes: state.changes + 1));
    add(const PlannerTodayRequested(refresh: true));
  }
}
