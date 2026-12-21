import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_note_entity.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_event.dart';
import '../../bloc/planner_note_editor_state.dart';

class PlannerNoteInputs extends StatelessWidget {
  const PlannerNoteInputs({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerNoteEditorBloc>();
    final style = AppTypography.bodyMedium.copyWith(color: p.textPrimary);
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.showTitleError != b.showTitleError || a.template != b.template,
      builder: (context, s) {
        final meeting = s.template == PlannerNoteTemplate.meeting;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlannerFieldLabel('Template'),
            PlannerChoiceChips<PlannerNoteTemplate>(
              options: PlannerNoteTemplate.values,
              isSelected: (t) => t == s.template,
              label: (t) => t == PlannerNoteTemplate.meeting
                  ? 'Meeting minutes'
                  : 'General',
              onTap: (t) => bloc.add(PlannerNoteTemplateChanged(t)),
            ),
            const PlannerFieldLabel('Subject *'),
            TextFormField(
              initialValue: s.title,
              style: style,
              textCapitalization: TextCapitalization.sentences,
              decoration: plannerInputDecoration(
                p,
                hint: meeting ? 'Meeting subject' : 'Note title',
                error: s.showTitleError ? 'Add a subject to save' : null,
              ),
              onChanged: (v) => bloc.add(PlannerNoteTitleChanged(v)),
            ),
            PlannerFieldLabel(meeting ? 'Discussion' : 'Note'),
            TextFormField(
              initialValue: s.body,
              style: style,
              minLines: 5,
              maxLines: 12,
              textCapitalization: TextCapitalization.sentences,
              decoration: plannerInputDecoration(p, hint: 'Write here'),
              onChanged: (v) => bloc.add(PlannerNoteBodyChanged(v)),
            ),
          ],
        );
      },
    );
  }
}
