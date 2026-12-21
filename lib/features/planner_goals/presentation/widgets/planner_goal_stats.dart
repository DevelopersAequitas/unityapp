import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../utils/planner_goal_formatters.dart';

/// The lines under the bar: remaining, days left, daily need, pace gap, last
/// update and next action.
class PlannerGoalStats extends StatelessWidget {
  final PlannerGoalEntity goal;
  final DateTime now;

  const PlannerGoalStats({super.key, required this.goal, required this.now});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final g = goal;
    final gap = g.paceGap(now);
    final perDay = g.requiredPerDay(now);
    final lines = <String>[
      if (g.remaining != null && g.targetType != PlannerTargetType.frequency)
        '${PlannerGoalFormatters.value(g, g.remaining!)} remaining',
      '${g.daysLeft(now)} days left',
      if (perDay != null)
        '${PlannerGoalFormatters.value(g, perDay)} per day required',
      if (gap != null)
        g.targetType == PlannerTargetType.currency
            ? '${PlannerGoalFormatters.money(gap)} behind today\'s pace'
            : '${gap.ceil()} more to reach today\'s pace',
      if (g.lastUpdate != null) 'Last update: ${g.lastUpdate}',
      if (g.nextAction != null && g.nextAction!.isNotEmpty)
        'Next action: ${g.nextAction}',
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line,
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
