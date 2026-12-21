import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../../domain/entities/planner_goal_presets.dart';

export 'planner_goal_editor_tracking_events.dart';

abstract class PlannerGoalEditorEvent extends Equatable {
  const PlannerGoalEditorEvent();

  @override
  List<Object?> get props => [];
}

class GoalStepRequested extends PlannerGoalEditorEvent {
  final int step;

  const GoalStepRequested(this.step);

  @override
  List<Object?> get props => [step];
}

class GoalPresetChosen extends PlannerGoalEditorEvent {
  final PlannerGoalPreset preset;

  const GoalPresetChosen(this.preset);

  @override
  List<Object?> get props => [preset];
}

class GoalNameChanged extends PlannerGoalEditorEvent {
  final String value;

  const GoalNameChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class GoalTypeChanged extends PlannerGoalEditorEvent {
  final PlannerTargetType value;

  const GoalTypeChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class GoalBaselineChanged extends PlannerGoalEditorEvent {
  final double value;

  const GoalBaselineChanged(this.value);

  @override
  List<Object?> get props => [value];
}

/// A null value means the field was cleared.
class GoalTargetChanged extends PlannerGoalEditorEvent {
  final double? value;

  const GoalTargetChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class GoalPeriodChanged extends PlannerGoalEditorEvent {
  final DateTime? start;
  final DateTime? end;

  const GoalPeriodChanged({this.start, this.end});

  @override
  List<Object?> get props => [start, end];
}
