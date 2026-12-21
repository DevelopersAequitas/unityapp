import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_person_entity.dart';
import '../../domain/entities/planner_task_entity.dart';

export 'planner_task_editor_detail_events.dart';

abstract class PlannerTaskEditorEvent extends Equatable {
  const PlannerTaskEditorEvent();

  @override
  List<Object?> get props => [];
}

class PlannerEditorTitleChanged extends PlannerTaskEditorEvent {
  final String value;

  const PlannerEditorTitleChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerEditorDescriptionChanged extends PlannerTaskEditorEvent {
  final String value;

  const PlannerEditorDescriptionChanged(this.value);

  @override
  List<Object?> get props => [value];
}

/// Passing a null [dueAt] removes the due date and its reminders.
class PlannerEditorDueChanged extends PlannerTaskEditorEvent {
  final DateTime? dueAt;
  final bool isAllDay;

  const PlannerEditorDueChanged(this.dueAt, {this.isAllDay = false});

  @override
  List<Object?> get props => [dueAt, isAllDay];
}

class PlannerEditorPriorityChanged extends PlannerTaskEditorEvent {
  final PlannerTaskPriority value;

  const PlannerEditorPriorityChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerEditorStatusChanged extends PlannerTaskEditorEvent {
  final PlannerTaskStatus value;

  const PlannerEditorStatusChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerEditorFollowUpChanged extends PlannerTaskEditorEvent {
  final bool value;

  const PlannerEditorFollowUpChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerEditorReminderToggled extends PlannerTaskEditorEvent {
  final int offsetMinutes;

  const PlannerEditorReminderToggled(this.offsetMinutes);

  @override
  List<Object?> get props => [offsetMinutes];
}

class PlannerEditorPersonAdded extends PlannerTaskEditorEvent {
  final PlannerPersonEntity person;

  const PlannerEditorPersonAdded(this.person);

  @override
  List<Object?> get props => [person];
}

class PlannerEditorPersonRemoved extends PlannerTaskEditorEvent {
  final String personId;

  const PlannerEditorPersonRemoved(this.personId);

  @override
  List<Object?> get props => [personId];
}

class PlannerEditorSubmitted extends PlannerTaskEditorEvent {
  const PlannerEditorSubmitted();
}

class PlannerEditorDeleteRequested extends PlannerTaskEditorEvent {
  const PlannerEditorDeleteRequested();
}
