import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_task_details.dart';
import '../../utils/planner_palette.dart';
import '../planner_task_check_button.dart';
import 'planner_add_field.dart';
import 'planner_details_scope.dart';
import 'planner_field_label.dart';

/// Subtasks: "Draft done / Check pricing next", with a count in the label.
class PlannerSubtasksSection extends StatelessWidget {
  const PlannerSubtasksSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return PlannerDetailsScope(
      changed: (a, b) => a.subtasks != b.subtasks,
      builder: (context, d, update) {
        final list = d.subtasks;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PlannerFieldLabel(
              list.isEmpty
                  ? 'Subtasks'
                  : 'Subtasks · ${d.doneSubtasks} of ${list.length}',
            ),
            for (var i = 0; i < list.length; i++)
              Row(
                children: [
                  PlannerTaskCheckButton(
                    done: list[i].isDone,
                    color: p.accent,
                    idle: p.textDisabled,
                    onPressed: () => update(
                      d.copyWith(
                        subtasks: [
                          for (var j = 0; j < list.length; j++)
                            j == i
                                ? list[j].copyWith(isDone: !list[j].isDone)
                                : list[j],
                        ],
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      list[i].title,
                      style: AppTypography.bodyLarge.copyWith(
                        color: list[i].isDone ? p.textDisabled : p.textPrimary,
                        decoration: list[i].isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                  IconButton(
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    tooltip: 'Remove subtask',
                    icon: Icon(Icons.close, size: 20, color: p.textSecondary),
                    onPressed: () => update(
                      d.copyWith(
                        subtasks: [
                          for (var j = 0; j < list.length; j++)
                            if (j != i) list[j],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 4),
            PlannerAddField(
              hint: 'Add a subtask and press done',
              resetKey: 'sub-${list.length}',
              onSubmit: (v) => update(
                d.copyWith(
                  subtasks: [
                    ...list,
                    PlannerSubtask(title: v),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
