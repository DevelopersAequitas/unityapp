import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../utils/planner_palette.dart';
import 'planner_task_actions.dart';
import 'planner_task_tile_body.dart';

class PlannerTaskTile extends StatelessWidget {
  final PlannerTaskEntity task;
  final VoidCallback onTap;
  final PlannerTaskActions actions;

  /// Draws the task as finished before the change is saved.
  final bool showDone;

  const PlannerTaskTile({
    super.key,
    required this.task,
    required this.onTap,
    required this.actions,
    this.showDone = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final now = DateTime.now();
    final done = showDone || task.status == PlannerTaskStatus.completed;
    final overdue = task.isOverdue(now);
    final accent = overdue
        ? p.danger
        : switch (task.priority) {
            PlannerTaskPriority.high => AppColor.error,
            PlannerTaskPriority.medium => AppColor.warning,
            PlannerTaskPriority.low => p.accent,
          };
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 200),
      opacity: done ? 0.6 : 1,
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            decoration: BoxDecoration(
              border: Border.all(color: p.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: done ? p.textDisabled : accent),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: PlannerTaskTileBody(
                        task: task,
                        actions: actions,
                        done: done,
                        overdue: overdue,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
