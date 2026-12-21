import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_date_picker_dialog.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../utils/planner_palette.dart';
import 'planner_task_actions.dart';

enum _Choice { inProgress, waiting, snooze, reschedule, cancel, delete }

/// The overflow menu on a task: quick status, snooze, reschedule, delete.
class PlannerTaskMenu extends StatelessWidget {
  final PlannerTaskEntity task;
  final PlannerTaskActions actions;

  const PlannerTaskMenu({super.key, required this.task, required this.actions});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    if (!task.isOpen && actions.onDelete == null) {
      return const SizedBox.shrink();
    }
    return PopupMenuButton<_Choice>(
      tooltip: 'More actions',
      icon: Icon(Icons.more_vert, size: 20, color: p.textSecondary),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      onSelected: (c) => _run(context, c),
      itemBuilder: (_) => [
        if (task.isOpen) ...[
          if (task.status != PlannerTaskStatus.inProgress)
            _item(_Choice.inProgress, 'Mark in progress'),
          if (task.status != PlannerTaskStatus.waiting)
            _item(_Choice.waiting, 'Waiting for reply'),
          if (task.dueAt != null && !task.isAllDay)
            _item(_Choice.snooze, 'Snooze 10 min'),
          _item(_Choice.reschedule, 'Reschedule'),
          _item(_Choice.cancel, 'Cancel task'),
        ],
        if (actions.onDelete != null) _item(_Choice.delete, 'Delete'),
      ],
    );
  }

  PopupMenuItem<_Choice> _item(_Choice c, String label) => PopupMenuItem(
    value: c,
    height: 48,
    child: Text(label, style: AppTypography.bodyLarge),
  );

  Future<void> _run(BuildContext context, _Choice c) async {
    switch (c) {
      case _Choice.inProgress:
        actions.onStatus(PlannerTaskStatus.inProgress);
      case _Choice.waiting:
        actions.onStatus(PlannerTaskStatus.waiting);
      case _Choice.cancel:
        actions.onStatus(PlannerTaskStatus.cancelled);
      case _Choice.snooze:
        actions.onSnooze();
      case _Choice.delete:
        actions.onDelete?.call();
      case _Choice.reschedule:
        await _reschedule(context);
    }
  }

  Future<void> _reschedule(BuildContext context) async {
    final now = DateTime.now();
    final due = task.dueAt ?? now;
    final picked = await AppDatePickerDialog.show(
      context,
      initialDate: due.isBefore(now) ? now : due,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
      title: 'Move to',
    );
    if (picked == null) return;
    // The time of day stays; only the date moves.
    final keepsTime = task.dueAt != null && !task.isAllDay;
    actions.onReschedule(
      DateTime(
        picked.year,
        picked.month,
        picked.day,
        keepsTime ? due.hour : 0,
        keepsTime ? due.minute : 0,
      ),
      !keepsTime,
    );
  }
}
