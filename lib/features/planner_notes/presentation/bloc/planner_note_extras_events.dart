import '../../domain/entities/planner_note_extras.dart';
import 'planner_note_editor_event.dart';

enum PlannerNoteInputMode { write, record }

enum PlannerNoteAiTask { none, summarizing }

class PlannerNoteModeChanged extends PlannerNoteEditorEvent {
  final PlannerNoteInputMode mode;

  const PlannerNoteModeChanged(this.mode);

  @override
  List<Object?> get props => [mode];
}

class PlannerNoteExtrasChanged extends PlannerNoteEditorEvent {
  final PlannerNoteExtras extras;

  const PlannerNoteExtrasChanged(this.extras);

  @override
  List<Object?> get props => [extras];
}

/// A file chosen on the device. It is uploaded, then attached.
class PlannerNoteFilePicked extends PlannerNoteEditorEvent {
  final String path;

  const PlannerNoteFilePicked(this.path);

  @override
  List<Object?> get props => [path];
}

/// A saved draft comes back: its subject, text and the recordings already
/// uploaded. The text field reloads.
class PlannerNoteDraftRestored extends PlannerNoteEditorEvent {
  final String title;
  final String body;
  final List<PlannerVoiceClip> clips;

  const PlannerNoteDraftRestored({
    required this.title,
    required this.body,
    this.clips = const [],
  });

  @override
  List<Object?> get props => [title, body, clips];
}

/// A finished voice recording. It is uploaded, then attached as a clip.
class PlannerNoteVoiceRecorded extends PlannerNoteEditorEvent {
  final String path;
  final int seconds;

  const PlannerNoteVoiceRecorded(this.path, this.seconds);

  @override
  List<Object?> get props => [path, seconds];
}
