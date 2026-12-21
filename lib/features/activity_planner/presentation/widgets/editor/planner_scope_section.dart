import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/save_planner_task_params.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import 'planner_choice_chips.dart';
import 'planner_field_label.dart';

/// Editing a repeating task: this occurrence only, or it and future ones.
class PlannerScopeSection extends StatelessWidget {
  const PlannerScopeSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) =>
          a.scope != b.scope || a.details.repeat != b.details.repeat,
      builder: (context, s) {
        if (!s.isEditing || s.details.repeat == null) {
          return const SizedBox.shrink();
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlannerFieldLabel('Apply changes to'),
            PlannerChoiceChips<PlannerRepeatScope>(
              options: PlannerRepeatScope.values,
              isSelected: (v) => v == s.scope,
              label: (v) => v == PlannerRepeatScope.thisOne
                  ? 'This task only'
                  : 'This and future',
              onTap: (v) => context.read<PlannerTaskEditorBloc>().add(
                PlannerEditorScopeChanged(v),
              ),
            ),
          ],
        );
      },
    );
  }
}
