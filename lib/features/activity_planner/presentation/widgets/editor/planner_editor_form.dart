import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../bloc/planner_task_editor_bloc.dart';
import 'planner_due_section.dart';
import 'planner_scope_section.dart';
import 'planner_section_card.dart';
import 'planner_text_inputs.dart';
import 'planner_editor_extras.dart';
import 'planner_priority_status.dart';

/// Quick add on top (title, due, priority, status). Everything else sits
/// behind "More details" so saving a task stays a few taps.
class PlannerEditorForm extends StatelessWidget {
  const PlannerEditorForm({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerTaskEditorBloc>();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      children: [
        const PlannerSectionCard(
          title: 'Task',
          icon: Icons.edit_note_outlined,
          child: PlannerTextInputs(),
        ),
        const PlannerSectionCard(
          title: 'Due',
          icon: Icons.event_outlined,
          child: PlannerDueSection(),
        ),
        PlannerSectionCard(
          title: 'Priority and status',
          icon: Icons.flag_outlined,
          child: PlannerPriorityStatus(bloc: bloc),
        ),
        const PlannerScopeSection(),
        const PlannerMoreDetails(),
        const PlannerDeleteButton(),
      ],
    );
  }
}
