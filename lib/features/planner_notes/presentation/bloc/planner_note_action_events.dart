import 'planner_note_editor_event.dart';

class PlannerActionItemAdded extends PlannerNoteEditorEvent {
  const PlannerActionItemAdded();
}

class PlannerActionItemTextChanged extends PlannerNoteEditorEvent {
  final String itemId;
  final String text;

  const PlannerActionItemTextChanged(this.itemId, this.text);

  @override
  List<Object?> get props => [itemId, text];
}

class PlannerActionItemToggled extends PlannerNoteEditorEvent {
  final String itemId;

  const PlannerActionItemToggled(this.itemId);

  @override
  List<Object?> get props => [itemId];
}

class PlannerActionItemRemoved extends PlannerNoteEditorEvent {
  final String itemId;

  const PlannerActionItemRemoved(this.itemId);

  @override
  List<Object?> get props => [itemId];
}

/// Turns a saved action item into a Peers task linked back to the note.
class PlannerActionItemTaskRequested extends PlannerNoteEditorEvent {
  final String itemId;

  const PlannerActionItemTaskRequested(this.itemId);

  @override
  List<Object?> get props => [itemId];
}
