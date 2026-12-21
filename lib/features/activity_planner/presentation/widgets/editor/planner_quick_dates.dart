import 'package:flutter/material.dart';
import '../../utils/planner_formatters.dart';
import 'planner_choice_chips.dart';

/// One-tap dates above the calendar picker: Today, Tomorrow, Next week.
class PlannerQuickDates extends StatelessWidget {
  final DateTime? due;
  final ValueChanged<DateTime> onPick;

  const PlannerQuickDates({super.key, required this.due, required this.onPick});

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    final today = _day(DateTime.now());
    final dates = {
      'Today': today,
      'Tomorrow': today.add(const Duration(days: 1)),
      'Next week': today.add(Duration(days: 8 - today.weekday)),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlannerChoiceChips<String>(
        options: dates.keys.toList(),
        isSelected: (k) => due != null && _day(due!) == dates[k],
        label: (k) =>
            k == 'Next week' ? 'Next ${PlannerFormatters.weekdayName(1)}' : k,
        onTap: (k) => onPick(dates[k]!),
      ),
    );
  }
}
