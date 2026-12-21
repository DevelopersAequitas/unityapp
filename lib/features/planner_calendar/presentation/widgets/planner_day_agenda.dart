import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_calendar_event_entity.dart';
import 'planner_event_tile.dart';

Future<void> plannerOpenMeeting(String url) async {
  final uri = Uri.tryParse(url);
  if (uri == null) return;
  await launchUrl(uri, mode: LaunchMode.externalApplication);
}

class PlannerDayAgenda extends StatelessWidget {
  final DateTime day;
  final List<PlannerCalendarEventEntity> events;

  const PlannerDayAgenda({super.key, required this.day, required this.events});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Text(
            PlannerFormatters.date(day, DateTime.now()),
            style: AppTypography.bodyLarge.copyWith(
              fontWeight: FontWeight.w500,
              color: p.textPrimary,
            ),
          ),
        ),
        if (events.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              'Nothing scheduled this day.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          )
        else
          for (final e in events)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: PlannerEventTile(
                event: e,
                onJoin: e.meetingUrl == null
                    ? null
                    : () => plannerOpenMeeting(e.meetingUrl!),
              ),
            ),
      ],
    );
  }
}
