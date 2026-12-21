import 'package:flutter/material.dart';
import '../../utils/planner_formatters.dart';
import 'planner_choice_chips.dart';

/// One-tap times for the usual moments of a day.
class PlannerQuickTimes extends StatelessWidget {
  final DateTime due;
  final bool isAllDay;
  final ValueChanged<DateTime> onPick;

  const PlannerQuickTimes({
    super.key,
    required this.due,
    required this.isAllDay,
    required this.onPick,
  });

  static const _hours = [9, 12, 15, 18];

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: PlannerChoiceChips<int>(
        options: _hours,
        isSelected: (h) => !isAllDay && due.hour == h && due.minute == 0,
        label: (h) =>
            PlannerFormatters.time(DateTime(due.year, due.month, due.day, h)),
        onTap: (h) => onPick(DateTime(due.year, due.month, due.day, h)),
      ),
    );
  }
}
