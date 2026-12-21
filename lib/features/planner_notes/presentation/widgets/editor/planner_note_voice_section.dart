import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/voice/voice_recorder_panel.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_state.dart';
import '../../bloc/planner_note_extras_events.dart';
import 'planner_note_clip_row.dart';

/// Record a voice note, and listen to the ones already saved. The recorder
/// is the shared one from `core/voice`, so any screen can use it.
class PlannerNoteVoiceSection extends StatelessWidget {
  const PlannerNoteVoiceSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.mode != b.mode ||
          a.isUploading != b.isUploading ||
          a.aiTask != b.aiTask ||
          a.extras.voiceClips != b.extras.voiceClips,
      builder: (context, s) {
        final clips = s.extras.voiceClips;
        final record = s.mode == PlannerNoteInputMode.record;
        if (!record && clips.isEmpty) return const SizedBox.shrink();
        final bloc = context.read<PlannerNoteEditorBloc>();
        return PlannerSectionCard(
          title: 'Voice notes',
          icon: Icons.mic_none_outlined,
          child: Column(
            children: [
              if (record)
                s.isUploading
                    ? Padding(
                        padding: const EdgeInsets.all(16),
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.accent,
                        ),
                      )
                    : VoiceRecorderPanel(
                        onRecorded: (v) => bloc.add(
                          PlannerNoteVoiceRecorded(v.path, v.seconds),
                        ),
                      ),
              for (final c in clips)
                PlannerNoteClipRow(
                  key: ValueKey(c.url),
                  clip: c,
                  onRemove: () => bloc.add(
                    PlannerNoteExtrasChanged(
                      s.extras.copyWith(
                        voiceClips: clips.where((x) => x != c).toList(),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
