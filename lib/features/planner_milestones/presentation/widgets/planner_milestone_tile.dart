import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../planner_milestone_formatters.dart';

class PlannerMilestoneTile extends StatelessWidget {
  final PlannerMilestoneEntity milestone;
  final VoidCallback onTap;

  const PlannerMilestoneTile({
    super.key,
    required this.milestone,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final now = DateTime.now();
    final overdue = milestone.isOverdue(now);
    final accent = milestone.isAchieved
        ? p.accent
        : (overdue ? p.danger : p.textDisabled);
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
                    padding: const EdgeInsets.all(12),
                    child: _content(p, now, overdue),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(PlannerPalette p, DateTime now, bool overdue) {
    return Row(
      children: [
        Icon(
          milestone.isAchieved
              ? Icons.emoji_events_outlined
              : Icons.flag_outlined,
          size: 24,
          color: milestone.isAchieved ? p.accent : p.textSecondary,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                milestone.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w500,
                  color: p.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _subtitle(now, overdue),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodySmall.copyWith(
                  color: overdue ? p.danger : p.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _subtitle(DateTime now, bool overdue) {
    final m = milestone;
    final date = m.isAchieved
        ? 'Achieved ${PlannerFormatters.date(m.achievedOn ?? m.targetDate, now)}'
        : '${overdue ? 'Overdue · ' : ''}${PlannerFormatters.date(m.targetDate, now)}';
    return [
      date,
      if (!m.isAchieved) PlannerMilestoneFormatters.tasks(m),
      if (m.goalName != null) m.goalName!,
      if (m.person != null) m.person!.name,
    ].join(' · ');
  }
}
