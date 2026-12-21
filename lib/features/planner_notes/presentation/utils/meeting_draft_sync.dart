import '../../domain/entities/planner_note_extras.dart';
import '../bloc/meeting_draft_cubit.dart';
import '../bloc/planner_note_editor_bloc.dart';
import '../bloc/planner_note_extras_events.dart';

/// Gives the note every recording that has been uploaded, so it is saved with
/// them. A recording is added once, in the order it was made.
class MeetingDraftSync {
  const MeetingDraftSync._();

  static void apply(PlannerNoteEditorBloc bloc, MeetingDraftState draft) {
    final extras = bloc.state.extras;
    final have = {for (final c in extras.voiceClips) c.url};
    final added = [
      for (final c in draft.draft.clips)
        if (c.url != null && !have.contains(c.url))
          PlannerVoiceClip(url: c.url!, seconds: c.seconds),
    ];
    if (added.isEmpty) return;
    bloc.add(
      PlannerNoteExtrasChanged(
        extras.copyWith(voiceClips: [...extras.voiceClips, ...added]),
      ),
    );
  }
}
