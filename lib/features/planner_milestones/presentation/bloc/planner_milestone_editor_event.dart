import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_link_option.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';

abstract class PlannerMilestoneEditorEvent extends Equatable {
  const PlannerMilestoneEditorEvent();

  @override
  List<Object?> get props => [];
}

class MilestoneTitleChanged extends PlannerMilestoneEditorEvent {
  final String value;

  const MilestoneTitleChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class MilestoneDateChanged extends PlannerMilestoneEditorEvent {
  final DateTime value;

  const MilestoneDateChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class MilestoneGoalChanged extends PlannerMilestoneEditorEvent {
  final PlannerLinkOption? goal;

  const MilestoneGoalChanged(this.goal);

  @override
  List<Object?> get props => [goal];
}

class MilestonePersonChanged extends PlannerMilestoneEditorEvent {
  final PlannerPersonEntity? person;

  const MilestonePersonChanged(this.person);

  @override
  List<Object?> get props => [person];
}

class MilestoneReminderToggled extends PlannerMilestoneEditorEvent {
  final int days;

  const MilestoneReminderToggled(this.days);

  @override
  List<Object?> get props => [days];
}

class MilestoneAnniversaryToggled extends PlannerMilestoneEditorEvent {
  const MilestoneAnniversaryToggled();
}

class MilestoneSubmitted extends PlannerMilestoneEditorEvent {
  const MilestoneSubmitted();
}

class MilestoneDeleteRequested extends PlannerMilestoneEditorEvent {
  const MilestoneDeleteRequested();
}
