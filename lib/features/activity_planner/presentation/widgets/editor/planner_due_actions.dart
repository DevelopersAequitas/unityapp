import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';

/// Date and time picking for the due section.
class PlannerDueActions {
  const PlannerDueActions._();

  static void emit(BuildContext context, DateTime? due, bool allDay) {
    context.read<PlannerTaskEditorBloc>().add(
      PlannerEditorDueChanged(due, isAllDay: allDay),
    );
  }

  static Future<void> pickDate(BuildContext context, DateTime? current) async {
    final now = DateTime.now();
    final picked = await AppDatePickerDialog.show(
      context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 5),
      title: 'Due date',
    );
    if (picked == null || !context.mounted) return;
    final hasTime = current != null && !isAllDay(context);
    emit(
      context,
      DateTime(
        picked.year,
        picked.month,
        picked.day,
        hasTime ? current.hour : 0,
        hasTime ? current.minute : 0,
      ),
      !hasTime,
    );
  }

  static bool isAllDay(BuildContext context) =>
      context.read<PlannerTaskEditorBloc>().state.isAllDay;

  static Future<void> pickTime(BuildContext context, DateTime due) async {
    final picked = await showTimePicker(
      context: context,
      helpText: 'Due time',
      initialTime: TimeOfDay(
        hour: isAllDay(context) ? 9 : due.hour,
        minute: isAllDay(context) ? 0 : due.minute,
      ),
    );
    if (picked == null || !context.mounted) return;
    emit(
      context,
      DateTime(due.year, due.month, due.day, picked.hour, picked.minute),
      false,
    );
  }

  static void pickDay(
    BuildContext context,
    DateTime day,
    DateTime? due,
    bool allDay,
  ) {
    final timed = due != null && !allDay;
    emit(
      context,
      DateTime(
        day.year,
        day.month,
        day.day,
        timed ? due.hour : 0,
        timed ? due.minute : 0,
      ),
      !timed,
    );
  }
}
