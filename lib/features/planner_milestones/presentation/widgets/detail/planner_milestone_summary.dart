import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_milestone_entity.dart';
import '../../planner_milestone_formatters.dart';

class PlannerMilestoneSummary extends StatelessWidget {
  final PlannerMilestoneEntity milestone;

  const PlannerMilestoneSummary({super.key, required this.milestone});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final m = milestone;
    final now = DateTime.now();
    final overdue = m.isOverdue(now);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          m.title,
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w500,
            color: p.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        _line(
          p,
          Icons.flag_outlined,
          m.isAchieved ? 'Achieved' : (overdue ? 'Overdue' : 'Open'),
          color: overdue ? p.danger : null,
        ),
        _line(
          p,
          Icons.calendar_today_outlined,
          'Target ${PlannerFormatters.date(m.targetDate, now)}',
        ),
        if (m.wasRescheduled)
          _line(
            p,
            Icons.history,
            'Originally ${PlannerFormatters.date(m.originalTargetDate, now)}',
          ),
        if (m.isAchieved && m.achievedOn != null)
          _line(
            p,
            Icons.emoji_events_outlined,
            'Done on ${PlannerFormatters.date(m.achievedOn!, now)}',
          ),
        if (m.goalName != null)
          _line(p, Icons.track_changes_outlined, m.goalName!),
        if (m.person != null) _line(p, Icons.person_outline, m.person!.name),
        if (m.reminderDays.isNotEmpty)
          _line(
            p,
            Icons.notifications_none,
            m.reminderDays.map(PlannerMilestoneFormatters.reminder).join(', '),
          ),
        if (m.hasAnniversary)
          _line(
            p,
            Icons.event_repeat_outlined,
            m.nextAnniversary == null
                ? 'Yearly anniversary'
                : 'Next anniversary ${PlannerFormatters.date(m.nextAnniversary!, now)}',
          ),
        if (m.evidenceName != null)
          _line(p, Icons.attach_file, m.evidenceName!),
      ],
    );
  }

  Widget _line(PlannerPalette p, IconData icon, String text, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? p.textSecondary),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyLarge.copyWith(
                color: color ?? p.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
