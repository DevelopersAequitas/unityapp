import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';

enum PlannerTasksStatus { initial, loading, success, failure }

class PlannerTasksState extends Equatable {
  final PlannerTasksStatus status;
  final PlannerTaskFilter filter;
  final List<PlannerTaskEntity> tasks;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  /// True while a pull-to-refresh is in flight. Every emission resets it.
  final bool isRefreshing;

  /// One-shot message for a failed action. Every emission resets it.
  final String? actionError;

  /// Goes up each time a task is finished, snoozed, moved or deleted, so the
  /// other lists know to reload.
  final int changes;

  const PlannerTasksState({
    this.status = PlannerTasksStatus.initial,
    this.filter = PlannerTaskFilter.open,
    this.tasks = const [],
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isRefreshing = false,
    this.actionError,
    this.changes = 0,
  });

  PlannerTasksState copyWith({
    PlannerTasksStatus? status,
    PlannerTaskFilter? filter,
    List<PlannerTaskEntity>? tasks,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool? isRefreshing,
    String? actionError,
    int? changes,
  }) {
    return PlannerTasksState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      tasks: tasks ?? this.tasks,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
      isRefreshing: isRefreshing ?? false,
      actionError: actionError,
      changes: changes ?? this.changes,
    );
  }

  @override
  List<Object?> get props => [
    status,
    filter,
    tasks,
    page,
    hasMore,
    isLoadingMore,
    errorMessage,
    isRefreshing,
    actionError,
    changes,
  ];
}
