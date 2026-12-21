import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';

/// One-tap periods: this month, this quarter, this year or the next 90 days.
class PlannerGoalQuickPeriods extends StatelessWidget {
  final DateTime start;
  final DateTime end;

  const PlannerGoalQuickPeriods({
    super.key,
    required this.start,
    required this.end,
  });

  @override
  Widget build(BuildContext context) {
    final n = DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final q = ((n.month - 1) ~/ 3) * 3 + 1;
    final options = <String, (DateTime, DateTime)>{
      'This month': (
        DateTime(n.year, n.month),
        DateTime(n.year, n.month + 1, 0),
      ),
      'This quarter': (DateTime(n.year, q), DateTime(n.year, q + 3, 0)),
      'This year': (DateTime(n.year), DateTime(n.year, 12, 31)),
      'Next 90 days': (today, today.add(const Duration(days: 90))),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlannerChoiceChips<String>(
        options: options.keys.toList(),
        isSelected: (k) => options[k]!.$1 == start && options[k]!.$2 == end,
        label: (k) => k,
        onTap: (k) => context.read<PlannerGoalEditorBloc>().add(
          GoalPeriodChanged(start: options[k]!.$1, end: options[k]!.$2),
        ),
      ),
    );
  }
}
