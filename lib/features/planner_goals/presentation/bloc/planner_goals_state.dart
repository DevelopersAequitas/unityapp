import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';

enum PlannerGoalsStatus { initial, loading, success, failure }

class PlannerGoalsState extends Equatable {
  final PlannerGoalsStatus status;
  final PlannerGoalFilter filter;
  final List<PlannerGoalEntity> goals;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  /// Reset on every emission.
  final bool isRefreshing;
  final String? actionError;

  const PlannerGoalsState({
    this.status = PlannerGoalsStatus.initial,
    this.filter = PlannerGoalFilter.active,
    this.goals = const [],
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isRefreshing = false,
    this.actionError,
  });

  PlannerGoalsState copyWith({
    PlannerGoalsStatus? status,
    PlannerGoalFilter? filter,
    List<PlannerGoalEntity>? goals,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool? isRefreshing,
    String? actionError,
  }) {
    return PlannerGoalsState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      goals: goals ?? this.goals,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
      isRefreshing: isRefreshing ?? false,
      actionError: actionError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    filter,
    goals,
    page,
    hasMore,
    isLoadingMore,
    errorMessage,
    isRefreshing,
    actionError,
  ];
}
