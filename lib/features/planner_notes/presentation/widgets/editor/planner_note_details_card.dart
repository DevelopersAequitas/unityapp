import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_field_label.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_state.dart';
import '../../bloc/planner_note_extras_events.dart';
import 'planner_note_files_field.dart';
import 'planner_note_reminder_row.dart';
import 'planner_note_tags_field.dart';

/// Tags, files and a reminder for the note.
class PlannerNoteDetailsCard extends StatelessWidget {
  const PlannerNoteDetailsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerNoteEditorBloc>();
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.extras != b.extras || a.isUploading != b.isUploading,
      builder: (context, s) {
        final x = s.extras;
        return PlannerSectionCard(
          title: 'Details',
          icon: Icons.tune_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlannerNoteTagsField(extras: x),
              PlannerNoteFilesField(extras: x, isUploading: s.isUploading),
              const PlannerFieldLabel('Reminder'),
              PlannerNoteReminderRow(
                remindAt: x.remindAt,
                onChanged: (d) => bloc.add(
                  PlannerNoteExtrasChanged(x.copyWith(remindAt: () => d)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
