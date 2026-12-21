import 'package:equatable/equatable.dart';
import '../../domain/entities/goal_params.dart';
import '../../domain/entities/planner_goal_entity.dart';

sealed class PlannerGoalDetailEvent extends Equatable {
  const PlannerGoalDetailEvent();

  @override
  List<Object?> get props => [];
}

class GoalDetailRequested extends PlannerGoalDetailEvent {
  const GoalDetailRequested();
}

/// The review or achievement flow returned an updated goal.
class GoalDetailReplaced extends PlannerGoalDetailEvent {
  final PlannerGoalEntity goal;

  const GoalDetailReplaced(this.goal);

  @override
  List<Object?> get props => [goal];
}

class GoalCheckInAdded extends PlannerGoalDetailEvent {
  final AddCheckInParams params;

  const GoalCheckInAdded(this.params);

  @override
  List<Object?> get props => [params];
}

/// Link the pending manual entry to a Peers deal, or keep it separate.
class GoalMatchResolved extends PlannerGoalDetailEvent {
  final bool link;

  const GoalMatchResolved({required this.link});

  @override
  List<Object?> get props => [link];
}

class GoalDeleted extends PlannerGoalDetailEvent {
  const GoalDeleted();
}
