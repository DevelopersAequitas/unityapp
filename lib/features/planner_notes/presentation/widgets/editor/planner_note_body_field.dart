import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../peers/presentation/widgets/peer_profile/peer_profile_notes_card.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_event.dart';
import '../../bloc/planner_note_editor_state.dart';
import 'planner_note_paper.dart';
import 'planner_ruled_painter.dart';

/// The ruled writing area. Each time Enter starts a new line, a dot appears
/// for it in the margin, left of the red line.
class PlannerNoteBodyField extends StatelessWidget {
  final bool meeting;

  const PlannerNoteBodyField({super.key, required this.meeting});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerNoteEditorBloc>();
    const size = PlannerNotePaper.fontSize;
    const lineHeight = PlannerNotePaper.lineHeight;
    final scaler = MediaQuery.textScalerOf(context);
    // The phone's text size scales the font, so the ruled lines scale too.
    final scale = scaler.scale(size) / size;
    // Font size and line height are fixed so every written line is exactly
    // one ruled line tall, however long the note gets.
    final write = AppTypography.bodyMedium.copyWith(
      color: PeerProfileNotesCard.noteTextColor,
      fontSize: size,
      height: lineHeight / size,
      leadingDistribution: TextLeadingDistribution.even,
    );
    final strut = StrutStyle(
      fontFamily: write.fontFamily,
      fontSize: size,
      height: lineHeight / size,
      leading: 0,
      forceStrutHeight: true,
    );
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) => a.body != b.body || a.bodyRevision != b.bodyRevision,
      builder: (context, s) => CustomPaint(
        painter: PlannerRuledPainter(
          lineHeight: lineHeight * scale,
          line: PeerProfileNotesCard.noteBorder,
          margin: AppColor.primaryPink.withValues(alpha: 0.35),
          dot: PeerProfileNotesCard.noteIconColor,
          text: s.body,
          textStyle: write,
          strut: strut,
          scaler: scaler,
        ),
        child: TextFormField(
          key: ValueKey('body-${s.bodyRevision}'),
          initialValue: s.body,
          style: write,
          strutStyle: strut,
          cursorColor: PeerProfileNotesCard.noteIconColor,
          cursorHeight: size * 1.25 * scale,
          cursorWidth: 1.5,
          minLines: 10,
          maxLines: null,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            border: InputBorder.none,
            isDense: true,
            contentPadding: const EdgeInsets.only(
              left: PlannerNotePaper.margin,
            ),
            hintText: meeting
                ? 'Who attended, what was decided'
                : 'Start writing',
            hintStyle: write.copyWith(
              color: PeerProfileNotesCard.noteIconColor.withValues(alpha: 0.6),
            ),
          ),
          onChanged: (v) => bloc.add(PlannerNoteBodyChanged(v)),
        ),
      ),
    );
  }
}
