import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/domain/entities/planner_link_option.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_check_in_entity.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../utils/planner_goal_formatters.dart';

/// Check-ins, adjustments (earlier targets are kept) and linked work.
class PlannerGoalHistorySections extends StatelessWidget {
  final PlannerGoalEntity goal;
  final List<PlannerCheckInEntity> checkIns;

  const PlannerGoalHistorySections({
    super.key,
    required this.goal,
    required this.checkIns,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final now = DateTime.now();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _title(p, 'Check-ins'),
        if (checkIns.isEmpty) _line(p, 'No check-ins yet.'),
        for (final c in checkIns)
          _line(
            p,
            '${PlannerFormatters.date(c.date, now)} · ${PlannerGoalFormatters.amount(goal.targetType, c.value)}'
            '${c.reference == null ? '' : ' · ${c.reference}'}'
            '${c.isAutomatic ? ' · automatic' : ''}'
            '${c.note == null ? '' : ' · ${c.note}'}',
          ),
        if (goal.history.isNotEmpty) ...[
          _title(p, 'Plan history'),
          for (final h in goal.history)
            _line(
              p,
              '${PlannerFormatters.date(h.at, now)} · was ${PlannerGoalFormatters.amount(goal.targetType, h.previousTarget)} by ${PlannerFormatters.date(h.previousEnd, now)} · ${h.reason}',
            ),
        ],
        _links(p, 'Linked tasks', goal.linkedTasks),
        _links(p, 'Linked notes', goal.linkedNotes),
        _links(p, 'Linked milestones', goal.linkedMilestones),
      ],
    );
  }

  Widget _links(PlannerPalette p, String title, List<PlannerLinkOption> items) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [_title(p, title), for (final i in items) _line(p, i.label)],
    );
  }

  Widget _title(PlannerPalette p, String text) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 8),
    child: Text(
      text,
      style: AppTypography.bodyLarge.copyWith(
        fontWeight: FontWeight.w500,
        color: p.textPrimary,
      ),
    ),
  );

  Widget _line(PlannerPalette p, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
    ),
  );
}
