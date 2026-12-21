import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';

sealed class PlannerTasksEvent extends Equatable {
  const PlannerTasksEvent();

  @override
  List<Object?> get props => [];
}

class PlannerTasksRequested extends PlannerTasksEvent {
  /// When null the bloc keeps the filter it already has.
  final PlannerTaskFilter? filter;
  final bool refresh;

  const PlannerTasksRequested({this.filter, this.refresh = false});

  @override
  List<Object?> get props => [filter, refresh];
}

class PlannerTasksLoadMoreRequested extends PlannerTasksEvent {
  const PlannerTasksLoadMoreRequested();
}

class PlannerTaskStatusChanged extends PlannerTasksEvent {
  final String taskId;
  final PlannerTaskStatus status;

  const PlannerTaskStatusChanged(this.taskId, this.status);

  @override
  List<Object?> get props => [taskId, status];
}

class PlannerTaskDeleted extends PlannerTasksEvent {
  final String taskId;

  const PlannerTaskDeleted(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class PlannerTaskSnoozed extends PlannerTasksEvent {
  final String taskId;

  const PlannerTaskSnoozed(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class PlannerTaskRescheduled extends PlannerTasksEvent {
  final String taskId;
  final DateTime dueAt;
  final bool isAllDay;

  const PlannerTaskRescheduled(this.taskId, this.dueAt, this.isAllDay);

  @override
  List<Object?> get props => [taskId, dueAt, isAllDay];
}

/// Title only. Details can be added later by opening the task.
class PlannerTaskQuickAdded extends PlannerTasksEvent {
  final String title;

  const PlannerTaskQuickAdded(this.title);

  @override
  List<Object?> get props => [title];
}
