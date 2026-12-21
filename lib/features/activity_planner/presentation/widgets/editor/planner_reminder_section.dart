import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_formatters.dart';
import 'planner_choice_chips.dart';
import 'planner_field_label.dart';

/// Reminders move the alert, not the due date, so they only make sense once
/// a due date exists.
class PlannerReminderSection extends StatelessWidget {
  const PlannerReminderSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) =>
          (a.dueAt == null) != (b.dueAt == null) ||
          a.reminderOffsets != b.reminderOffsets,
      builder: (context, s) {
        if (s.dueAt == null) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlannerFieldLabel('Reminders'),
            PlannerChoiceChips<int>(
              options: PlannerFormatters.reminderOptions,
              isSelected: s.reminderOffsets.contains,
              label: PlannerFormatters.reminder,
              onTap: (m) => context.read<PlannerTaskEditorBloc>().add(
                PlannerEditorReminderToggled(m),
              ),
            ),
          ],
        );
      },
    );
  }
}
