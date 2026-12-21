import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../utils/planner_goal_formatters.dart';
import 'planner_goal_progress_bar.dart';
import 'planner_goal_stats.dart';

/// The dashboard card from the goal dashboard page.
class PlannerGoalCard extends StatelessWidget {
  final PlannerGoalEntity goal;
  final VoidCallback onTap;

  const PlannerGoalCard({super.key, required this.goal, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final now = DateTime.now();
    final risky = goal.status == PlannerGoalStatus.atRisk;
    final accent = goal.status == PlannerGoalStatus.achieved
        ? p.accent
        : (risky ? p.danger : p.textDisabled);
    return Material(
      color: p.surface,
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(16),
          ),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 4, color: accent),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _content(p, now, risky),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(PlannerPalette p, DateTime now, bool risky) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                goal.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w500,
                  color: p.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              PlannerGoalFormatters.status(goal.status),
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
                color: risky ? p.danger : p.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (goal.targetType != PlannerTargetType.yesNo)
          Text(
            '${PlannerGoalFormatters.value(goal, goal.current)} of ${PlannerGoalFormatters.value(goal, goal.target)}',
            style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
          ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: PlannerGoalProgressBar(
                progress: goal.progress,
                expected: goal.isOpen ? goal.expectedProgress(now) : null,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              PlannerGoalFormatters.percent(goal.progress),
              style: AppTypography.bodyLarge.copyWith(
                fontWeight: FontWeight.w500,
                color: p.textPrimary,
              ),
            ),
          ],
        ),
        if (goal.isOpen) PlannerGoalStats(goal: goal, now: now),
      ],
    );
  }
}
