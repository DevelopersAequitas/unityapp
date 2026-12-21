import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_goal_enums.dart';

sealed class PlannerGoalsEvent extends Equatable {
  const PlannerGoalsEvent();

  @override
  List<Object?> get props => [];
}

class PlannerGoalsRequested extends PlannerGoalsEvent {
  final PlannerGoalFilter? filter;
  final bool refresh;

  const PlannerGoalsRequested({this.filter, this.refresh = false});

  @override
  List<Object?> get props => [filter, refresh];
}

class PlannerGoalsLoadMoreRequested extends PlannerGoalsEvent {
  const PlannerGoalsLoadMoreRequested();
}
