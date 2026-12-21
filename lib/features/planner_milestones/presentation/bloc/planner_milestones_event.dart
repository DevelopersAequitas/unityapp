import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_milestone_page_entity.dart';

sealed class PlannerMilestonesEvent extends Equatable {
  const PlannerMilestonesEvent();

  @override
  List<Object?> get props => [];
}

class PlannerMilestonesRequested extends PlannerMilestonesEvent {
  final PlannerMilestoneView? view;
  final bool refresh;

  const PlannerMilestonesRequested({this.view, this.refresh = false});

  @override
  List<Object?> get props => [view, refresh];
}

class PlannerMilestonesLoadMoreRequested extends PlannerMilestonesEvent {
  const PlannerMilestonesLoadMoreRequested();
}
