import '../../../activity_planner/domain/entities/planner_link_option.dart';
import '../../domain/entities/planner_goal_enums.dart';
import 'planner_goal_editor_event.dart';

enum PlannerLinkKind { task, note, milestone }

class GoalTrackingChanged extends PlannerGoalEditorEvent {
  final PlannerTrackingMode mode;

  const GoalTrackingChanged(this.mode);

  @override
  List<Object?> get props => [mode];
}

class GoalSourceChanged extends PlannerGoalEditorEvent {
  final PlannerGoalSource source;

  const GoalSourceChanged(this.source);

  @override
  List<Object?> get props => [source];
}

/// Pass a null weekday to switch the weekly check-in off.
class GoalCheckInChanged extends PlannerGoalEditorEvent {
  final int? weekday;
  final int? minutes;

  const GoalCheckInChanged({this.weekday, this.minutes});

  @override
  List<Object?> get props => [weekday, minutes];
}

class GoalLinkToggled extends PlannerGoalEditorEvent {
  final PlannerLinkKind kind;
  final PlannerLinkOption option;

  const GoalLinkToggled(this.kind, this.option);

  @override
  List<Object?> get props => [kind, option];
}

class GoalSubmitted extends PlannerGoalEditorEvent {
  const GoalSubmitted();
}
