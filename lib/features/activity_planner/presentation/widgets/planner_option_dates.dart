import 'package:flutter/material.dart';
import '../bloc/planner_capture_cubit.dart';

/// The date choices shared by the task and milestone options: a quick day, or
/// a picker for a date (and optionally a time).
class PlannerOptionDates {
  const PlannerOptionDates._();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  static Future<void> choose(
    BuildContext context,
    PlannerCaptureCubit cubit,
    String choice,
  ) async {
    final today = _day(DateTime.now());
    switch (choice) {
      case 'today':
        cubit.whenChosen(today, hasTime: false);
      case 'tomorrow':
        cubit.whenChosen(today.add(const Duration(days: 1)), hasTime: false);
      case 'week':
        cubit.whenChosen(
          today.add(Duration(days: 8 - today.weekday)),
          hasTime: false,
        );
      case 'date':
        await _pick(context, cubit, withTime: false);
      case 'time':
        await _pick(context, cubit, withTime: true);
      default:
        // A reminder counts back from the date, so it goes with it.
        cubit.whenChosen(null, hasTime: false);
        cubit.reminderChosen(null);
    }
  }

  static Future<void> _pick(
    BuildContext context,
    PlannerCaptureCubit cubit, {
    required bool withTime,
  }) async {
    final now = DateTime.now();
    final day = await showDatePicker(
      context: context,
      initialDate: cubit.state.when ?? now,
      firstDate: _day(now),
      lastDate: DateTime(now.year + 5),
    );
    if (day == null || !context.mounted) return;
    TimeOfDay? time;
    if (withTime) {
      time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(cubit.state.when ?? now),
      );
    }
    cubit.whenChosen(
      DateTime(
        day.year,
        day.month,
        day.day,
        time?.hour ?? 0,
        time?.minute ?? 0,
      ),
      hasTime: time != null,
    );
  }
}
