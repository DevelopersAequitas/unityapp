import 'package:flutter/material.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../bloc/planner_capture_cubit.dart';
import '../utils/planner_formatters.dart';
import 'planner_option_chip.dart';
import 'planner_option_dates.dart';

/// Due date, reminder and priority for a task written in the bottom bar.
class PlannerTaskOptionChips {
  const PlannerTaskOptionChips._();

  static List<Widget> build(
    BuildContext context,
    PlannerCaptureCubit cubit,
    PlannerCaptureState s,
  ) {
    final now = DateTime.now();
    final when = s.whenChosen ? s.chosenWhen : null;
    return [
      PlannerOptionChip<String>(
        icon: Icons.event_outlined,
        label: when == null
            ? 'Due date'
            : 'Due: ${PlannerFormatters.date(when, now)}'
                  '${s.chosenHasTime ? ', ${PlannerFormatters.time(when)}' : ''}',
        isActive: when != null,
        onSelected: (v) => PlannerOptionDates.choose(context, cubit, v),
        menu: (_) => const [
          PopupMenuItem(value: 'today', child: Text('Today')),
          PopupMenuItem(value: 'tomorrow', child: Text('Tomorrow')),
          PopupMenuItem(value: 'week', child: Text('Next week')),
          PopupMenuItem(value: 'date', child: Text('Pick a date')),
          PopupMenuItem(value: 'time', child: Text('Pick a date and time')),
          PopupMenuItem(value: 'none', child: Text('No due date')),
        ],
      ),
      PlannerOptionChip<int>(
        icon: Icons.notifications_none_outlined,
        label: s.reminderMinutes == null
            ? 'Reminder'
            : 'Remind: ${PlannerFormatters.reminder(s.reminderMinutes!)}',
        isActive: s.reminderMinutes != null,
        // A reminder counts back from a due date.
        menu: when == null
            ? (_) => const [
                PopupMenuItem<int>(
                  enabled: false,
                  child: Text('Set a due date first'),
                ),
              ]
            : (_) => [
                for (final m in PlannerFormatters.reminderOptions)
                  PopupMenuItem(
                    value: m,
                    child: Text(PlannerFormatters.reminder(m)),
                  ),
                const PopupMenuItem(value: -1, child: Text('No reminder')),
              ],
        onSelected: (m) => cubit.reminderChosen(m < 0 ? null : m),
      ),
      PlannerOptionChip<int>(
        icon: Icons.flag_outlined,
        label: s.chosenPriority == null
            ? 'Priority'
            : 'Priority: ${PlannerFormatters.priority(s.chosenPriority!)}',
        isActive: s.chosenPriority != null,
        onSelected: (i) =>
            cubit.priorityChosen(i < 0 ? null : PlannerTaskPriority.values[i]),
        menu: (_) => [
          for (final p in PlannerTaskPriority.values)
            PopupMenuItem(
              value: p.index,
              child: Text(PlannerFormatters.priority(p)),
            ),
          const PopupMenuItem(value: -1, child: Text('Not set')),
        ],
      ),
    ];
  }
}
