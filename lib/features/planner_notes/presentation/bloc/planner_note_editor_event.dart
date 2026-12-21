import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_person_entity.dart';
import '../../domain/entities/planner_note_entity.dart';

abstract class PlannerNoteEditorEvent extends Equatable {
  const PlannerNoteEditorEvent();

  @override
  List<Object?> get props => [];
}

class PlannerNoteTitleChanged extends PlannerNoteEditorEvent {
  final String value;

  const PlannerNoteTitleChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerNoteBodyChanged extends PlannerNoteEditorEvent {
  final String value;

  const PlannerNoteBodyChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerNoteTemplateChanged extends PlannerNoteEditorEvent {
  final PlannerNoteTemplate value;

  const PlannerNoteTemplateChanged(this.value);

  @override
  List<Object?> get props => [value];
}

class PlannerNotePinToggled extends PlannerNoteEditorEvent {
  const PlannerNotePinToggled();
}

class PlannerNotePersonAdded extends PlannerNoteEditorEvent {
  final PlannerPersonEntity person;

  const PlannerNotePersonAdded(this.person);

  @override
  List<Object?> get props => [person];
}

class PlannerNotePersonRemoved extends PlannerNoteEditorEvent {
  final String personId;

  const PlannerNotePersonRemoved(this.personId);

  @override
  List<Object?> get props => [personId];
}

class PlannerNoteSubmitted extends PlannerNoteEditorEvent {
  const PlannerNoteSubmitted();
}

class PlannerNoteDeleteRequested extends PlannerNoteEditorEvent {
  const PlannerNoteDeleteRequested();
}
