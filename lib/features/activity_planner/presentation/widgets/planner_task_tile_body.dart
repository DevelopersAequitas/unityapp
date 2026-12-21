import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../utils/planner_formatters.dart';
import '../utils/planner_palette.dart';
import 'planner_priority_dot.dart';
import 'planner_task_actions.dart';
import 'planner_task_check_button.dart';
import 'planner_task_menu.dart';

/// Check button, title, due line, meta line, priority dot and menu.
class PlannerTaskTileBody extends StatelessWidget {
  final PlannerTaskEntity task;
  final PlannerTaskActions actions;
  final bool done;
  final bool overdue;

  const PlannerTaskTileBody({
    super.key,
    required this.task,
    required this.actions,
    required this.done,
    required this.overdue,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final now = DateTime.now();
    final meta = PlannerFormatters.taskMeta(task);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlannerTaskCheckButton(
          done: done,
          color: p.accent,
          idle: p.textDisabled,
          onPressed: () => actions.onStatus(
            done ? PlannerTaskStatus.todo : PlannerTaskStatus.completed,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                task.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w500,
                  color: done ? p.textDisabled : p.textPrimary,
                  decoration: done ? TextDecoration.lineThrough : null,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                PlannerFormatters.due(task, now),
                style: AppTypography.bodySmall.copyWith(
                  color: overdue ? p.danger : p.textSecondary,
                ),
              ),
              if (meta.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    meta,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        PlannerPriorityDot(priority: task.priority, idle: p.textDisabled),
        PlannerTaskMenu(task: task, actions: actions),
      ],
    );
  }
}
