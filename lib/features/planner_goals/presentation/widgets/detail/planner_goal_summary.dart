import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../utils/planner_goal_formatters.dart';
import '../planner_goal_progress_bar.dart';
import '../planner_goal_stats.dart';

/// Dashboard numbers plus the plan behind them.
class PlannerGoalSummary extends StatelessWidget {
  final PlannerGoalEntity goal;

  const PlannerGoalSummary({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final g = goal;
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          g.name,
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w500,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          PlannerGoalFormatters.status(g.status),
          style: AppTypography.bodyLarge.copyWith(
            fontWeight: FontWeight.w500,
            color: g.status == PlannerGoalStatus.atRisk ? p.danger : p.accent,
          ),
        ),
        const SizedBox(height: 12),
        if (g.targetType != PlannerTargetType.yesNo)
          Text(
            '${PlannerGoalFormatters.value(g, g.current)} of ${PlannerGoalFormatters.value(g, g.target)}',
            style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: PlannerGoalProgressBar(
                progress: g.progress,
                expected: g.isOpen ? g.expectedProgress(now) : null,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              PlannerGoalFormatters.percent(g.progress),
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
        if (g.isOpen) PlannerGoalStats(goal: g, now: now),
        const SizedBox(height: 12),
        _line(
          p,
          '${PlannerFormatters.date(g.periodStart, now)} to ${PlannerFormatters.date(g.periodEnd, now)}',
        ),
        _line(
          p,
          '${PlannerGoalFormatters.type(g.targetType)} · ${PlannerGoalFormatters.tracking(g.tracking)} tracking',
        ),
        _line(p, 'Counts: ${PlannerGoalFormatters.countRule(g)}'),
        _line(p, PlannerGoalFormatters.checkIn(g)),
        if (g.parentGoalName != null)
          _line(p, 'Checkpoint toward ${g.parentGoalName}'),
        _line(p, 'Private to you'),
      ],
    );
  }

  Widget _line(PlannerPalette p, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 4),
    child: Text(
      text,
      style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
    ),
  );
}
