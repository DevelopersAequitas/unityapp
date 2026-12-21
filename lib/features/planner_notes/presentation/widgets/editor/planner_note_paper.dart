import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../peers/presentation/widgets/peer_profile/peer_profile_notes_card.dart';
import '../../../domain/entities/planner_note_entity.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_event.dart';
import '../../bloc/planner_note_editor_state.dart';
import '../../bloc/planner_note_extras_events.dart';
import 'planner_note_body_field.dart';

/// The page of a notebook: subject on top, then ruled lines to write on,
/// with a faint red margin line down the left like a real pad.
class PlannerNotePaper extends StatelessWidget {
  const PlannerNotePaper({super.key});

  static const double lineHeight = 28;
  static const double margin = 40;
  static const double fontSize = 16;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerNoteEditorBloc>();
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.showTitleError != b.showTitleError ||
          a.template != b.template ||
          a.mode != b.mode,
      builder: (context, s) {
        final meeting = s.template == PlannerNoteTemplate.meeting;
        final titleOnly = s.mode == PlannerNoteInputMode.record;
        return Container(
          decoration: BoxDecoration(
            color: PeerProfileNotesCard.noteBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: PeerProfileNotesCard.noteBorder),
            boxShadow: [
              BoxShadow(
                color: PeerProfileNotesCard.noteTextColor.withValues(
                  alpha: 0.06,
                ),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextFormField(
                initialValue: s.title,
                cursorColor: PeerProfileNotesCard.noteIconColor,
                style: AppTypography.titleMedium.copyWith(
                  color: PeerProfileNotesCard.noteTextColor,
                ),
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  hintText: meeting ? 'Meeting subject' : 'Subject',
                  hintStyle: AppTypography.titleMedium.copyWith(
                    color: PeerProfileNotesCard.noteIconColor.withValues(
                      alpha: 0.6,
                    ),
                  ),
                  errorText: s.showTitleError ? 'Add a subject to save' : null,
                ),
                onChanged: (v) => bloc.add(PlannerNoteTitleChanged(v)),
              ),
              if (!titleOnly)
                Divider(color: PeerProfileNotesCard.noteBorder, height: 16),
              if (!titleOnly) PlannerNoteBodyField(meeting: meeting),
            ],
          ),
        );
      },
    );
  }
}
