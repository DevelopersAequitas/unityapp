import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';

/// One-tap target dates: a week, a month, three months or the year end.
class PlannerMilestoneQuickDates extends StatelessWidget {
  final DateTime? date;
  final ValueChanged<DateTime> onPick;

  const PlannerMilestoneQuickDates({
    super.key,
    required this.date,
    required this.onPick,
  });

  @override
  Widget build(BuildContext context) {
    final t = DateTime.now();
    final today = DateTime(t.year, t.month, t.day);
    final options = {
      'In 1 week': today.add(const Duration(days: 7)),
      'In 1 month': DateTime(today.year, today.month + 1, today.day),
      'In 3 months': DateTime(today.year, today.month + 3, today.day),
      'End of year': DateTime(today.year, 12, 31),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlannerChoiceChips<String>(
        options: options.keys.toList(),
        isSelected: (k) => date == options[k],
        label: (k) => k,
        onTap: (k) => onPick(options[k]!),
      ),
    );
  }
}
