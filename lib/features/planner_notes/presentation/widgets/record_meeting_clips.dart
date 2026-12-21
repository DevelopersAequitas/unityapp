import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/voice/voice_clip_player.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../domain/entities/meeting_draft.dart';
import '../../domain/entities/planner_note_extras.dart';
import '../bloc/meeting_draft_cubit.dart';
import '../bloc/planner_note_editor_bloc.dart';
import '../bloc/planner_note_editor_state.dart';
import '../bloc/planner_note_extras_events.dart';
import 'editor/planner_note_clip_row.dart';

/// The recordings made so far. One that is not uploaded yet is kept on the
/// phone and goes up on Save.
class RecordMeetingClips extends StatelessWidget {
  const RecordMeetingClips({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerNoteEditorBloc>();
    final draft = context.read<MeetingDraftCubit>();
    return BlocBuilder<MeetingDraftCubit, MeetingDraftState>(
      buildWhen: (a, b) => a.draft.clips != b.draft.clips,
      builder: (context, d) =>
          BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
            buildWhen: (a, b) => a.extras.voiceClips != b.extras.voiceClips,
            builder: (context, s) {
              final clips = d.draft.clips;
              if (clips.isEmpty) return const SizedBox.shrink();
              return PlannerSectionCard(
                title: 'Recordings',
                icon: Icons.mic_none_outlined,
                child: Column(
                  children: [
                    for (final (i, c) in clips.indexed)
                      if (_uploaded(s, c) case final up?)
                        PlannerNoteClipRow(
                          key: ValueKey(c.path),
                          clip: up,
                          onRemove: () {
                            bloc.add(
                              PlannerNoteExtrasChanged(
                                s.extras.copyWith(
                                  voiceClips: [
                                    for (final x in s.extras.voiceClips)
                                      if (x != up) x,
                                  ],
                                ),
                              ),
                            );
                            draft.clipRemoved(c);
                          },
                        )
                      else
                        _PendingClip(
                          key: ValueKey(c.path),
                          clip: c,
                          part: clips.length > 1 ? i + 1 : null,
                          onRemove: () => draft.clipRemoved(c),
                          color: p.textSecondary,
                        ),
                  ],
                ),
              );
            },
          ),
    );
  }

  static PlannerVoiceClip? _uploaded(PlannerNoteEditorState s, DraftClip c) {
    if (c.url == null) return null;
    for (final v in s.extras.voiceClips) {
      if (v.url == c.url) return v;
    }
    return null;
  }
}

class _PendingClip extends StatelessWidget {
  final DraftClip clip;
  final int? part;
  final VoidCallback onRemove;
  final Color color;

  const _PendingClip({
    super.key,
    required this.clip,
    this.part,
    required this.onRemove,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          part == null ? 'Recording' : 'Part $part',
          style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
        ),
        Text(
          'Safe on your phone. Uploading...',
          style: AppTypography.bodySmall.copyWith(color: color),
        ),
        // It plays from the file on the phone, so it can be heard before it
        // is uploaded.
        VoiceClipPlayer(
          source: clip.path,
          seconds: clip.seconds,
          onRemove: onRemove,
        ),
      ],
    );
  }
}
