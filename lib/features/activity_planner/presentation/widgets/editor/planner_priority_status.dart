import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_task_entity.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_formatters.dart';
import '../../utils/planner_palette.dart';
import 'planner_choice_chips.dart';
import 'planner_field_label.dart';
import 'planner_follow_up_switch.dart';

class PlannerPriorityStatus extends StatelessWidget {
  final PlannerTaskEditorBloc bloc;

  const PlannerPriorityStatus({super.key, required this.bloc});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PlannerFieldLabel('Priority'),
        BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
          buildWhen: (a, b) => a.priority != b.priority,
          builder: (context, s) => PlannerChoiceChips<PlannerTaskPriority>(
            options: PlannerTaskPriority.values,
            isSelected: (v) => v == s.priority,
            label: PlannerFormatters.priority,
            onTap: (v) => bloc.add(PlannerEditorPriorityChanged(v)),
          ),
        ),
        const PlannerFieldLabel('Status'),
        BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
          buildWhen: (a, b) => a.taskStatus != b.taskStatus,
          builder: (context, s) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PlannerChoiceChips<PlannerTaskStatus>(
                options: PlannerTaskStatus.values,
                isSelected: (v) => v == s.taskStatus,
                label: PlannerFormatters.status,
                onTap: (v) => bloc.add(PlannerEditorStatusChanged(v)),
              ),
              if (s.taskStatus == PlannerTaskStatus.waiting)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Set the due date to the day you will follow up.',
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        const PlannerFollowUpSwitch(),
      ],
    );
  }
}
