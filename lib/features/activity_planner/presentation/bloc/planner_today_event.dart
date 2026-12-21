import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_task_entity.dart';

sealed class PlannerTodayEvent extends Equatable {
  const PlannerTodayEvent();

  @override
  List<Object?> get props => [];
}

class PlannerTodayRequested extends PlannerTodayEvent {
  final bool refresh;

  const PlannerTodayRequested({this.refresh = false});

  @override
  List<Object?> get props => [refresh];
}

class PlannerTodayTaskStatusChanged extends PlannerTodayEvent {
  final String taskId;
  final PlannerTaskStatus status;

  const PlannerTodayTaskStatusChanged(this.taskId, this.status);

  @override
  List<Object?> get props => [taskId, status];
}

class PlannerTodayTaskSnoozed extends PlannerTodayEvent {
  final String taskId;

  const PlannerTodayTaskSnoozed(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class PlannerTodayTaskRescheduled extends PlannerTodayEvent {
  final String taskId;
  final DateTime dueAt;
  final bool isAllDay;

  const PlannerTodayTaskRescheduled(this.taskId, this.dueAt, this.isAllDay);

  @override
  List<Object?> get props => [taskId, dueAt, isAllDay];
}
