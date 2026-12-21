import 'planner_note_editor_event.dart';

class PlannerNoteSummarizeRequested extends PlannerNoteEditorEvent {
  const PlannerNoteSummarizeRequested();
}

/// Put the summary at the top of the note.
class PlannerNoteSummaryApplied extends PlannerNoteEditorEvent {
  const PlannerNoteSummaryApplied();
}

class PlannerNoteSummaryDismissed extends PlannerNoteEditorEvent {
  const PlannerNoteSummaryDismissed();
}
