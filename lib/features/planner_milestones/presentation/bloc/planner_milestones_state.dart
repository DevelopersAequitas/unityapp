import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../../domain/entities/planner_milestone_page_entity.dart';

enum PlannerMilestonesStatus { initial, loading, success, failure }

class PlannerMilestonesState extends Equatable {
  final PlannerMilestonesStatus status;
  final PlannerMilestoneView view;
  final List<PlannerMilestoneEntity> items;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  /// Reset on every emission.
  final bool isRefreshing;
  final String? actionError;

  const PlannerMilestonesState({
    this.status = PlannerMilestonesStatus.initial,
    this.view = PlannerMilestoneView.keyDates,
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isRefreshing = false,
    this.actionError,
  });

  PlannerMilestonesState copyWith({
    PlannerMilestonesStatus? status,
    PlannerMilestoneView? view,
    List<PlannerMilestoneEntity>? items,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool? isRefreshing,
    String? actionError,
  }) {
    return PlannerMilestonesState(
      status: status ?? this.status,
      view: view ?? this.view,
      items: items ?? this.items,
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
    view,
    items,
    page,
    hasMore,
    isLoadingMore,
    errorMessage,
    isRefreshing,
    actionError,
  ];
}
