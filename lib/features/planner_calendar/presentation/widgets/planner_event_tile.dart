import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_side_bar_card.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_calendar_event_entity.dart';

class PlannerEventTile extends StatelessWidget {
  final PlannerCalendarEventEntity event;
  final VoidCallback? onJoin;

  const PlannerEventTile({super.key, required this.event, this.onJoin});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final task = event.source == PlannerEventSource.peersTask;
    final meeting = event.source == PlannerEventSource.meeting;
    return PlannerSideBarCard(
      accent: task || meeting ? p.accent : p.textDisabled,
      child: Row(
        children: [
          Icon(
            task
                ? Icons.check_circle_outline
                : meeting
                ? Icons.groups_outlined
                : Icons.event_outlined,
            size: 24,
            color: p.accent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyLarge.copyWith(
                    fontWeight: FontWeight.w500,
                    color: p.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _subtitle(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (onJoin != null)
            TextButton(
              onPressed: onJoin,
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              child: Text(
                'Join',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
            ),
        ],
      ),
    );
  }

  String _subtitle() {
    final when = event.isAllDay
        ? 'All day'
        : '${PlannerFormatters.time(event.start)} – ${PlannerFormatters.time(event.end)}';
    final source = switch (event.source) {
      PlannerEventSource.peersTask => 'Peers task',
      PlannerEventSource.meeting => 'Peers meeting',
      PlannerEventSource.device => event.calendarName,
    };
    return [when, if (source != null && source.isNotEmpty) source].join(' · ');
  }
}
