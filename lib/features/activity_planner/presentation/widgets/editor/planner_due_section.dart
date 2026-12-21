import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_formatters.dart';
import 'planner_all_day_row.dart';
import 'planner_due_actions.dart';
import 'planner_picker_button.dart';
import 'planner_quick_dates.dart';
import 'planner_quick_times.dart';

class PlannerDueSection extends StatelessWidget {
  const PlannerDueSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.dueAt != b.dueAt || a.isAllDay != b.isAllDay,
      builder: (context, s) {
        final due = s.dueAt;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PlannerQuickDates(
              due: due,
              onPick: (day) =>
                  PlannerDueActions.pickDay(context, day, due, s.isAllDay),
            ),
            Row(
              children: [
                Expanded(
                  child: PlannerPickerButton(
                    icon: Icons.calendar_today_outlined,
                    text: due == null
                        ? 'Pick a date'
                        : PlannerFormatters.fullDate(due),
                    onTap: () => PlannerDueActions.pickDate(context, due),
                  ),
                ),
                if (due != null) ...[
                  const SizedBox(width: 8),
                  Expanded(
                    child: PlannerPickerButton(
                      icon: Icons.schedule_outlined,
                      text: s.isAllDay
                          ? 'Add time'
                          : PlannerFormatters.time(due),
                      onTap: () => PlannerDueActions.pickTime(context, due),
                    ),
                  ),
                ],
              ],
            ),
            if (due != null)
              PlannerQuickTimes(
                due: due,
                isAllDay: s.isAllDay,
                onPick: (t) => PlannerDueActions.emit(context, t, false),
              ),
            if (due != null)
              PlannerAllDayRow(
                isAllDay: s.isAllDay,
                onToggle: (v) => v
                    ? PlannerDueActions.emit(
                        context,
                        DateTime(due.year, due.month, due.day),
                        true,
                      )
                    : PlannerDueActions.pickTime(context, due),
                onClear: () => PlannerDueActions.emit(context, null, false),
              ),
          ],
        );
      },
    );
  }
}
