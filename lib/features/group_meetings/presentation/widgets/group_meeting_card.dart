import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../utils/group_meeting_format.dart';
import 'group_meeting_surfaces.dart';

/// A meeting in the lists.
class GroupMeetingCard extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final VoidCallback onTap;

  const GroupMeetingCard({
    super.key,
    required this.meeting,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final (status, color) = GroupMeetingFormat.status(meeting.status);
    final going = meeting.accepted.length + 1;
    final waiting = meeting.withStatus(GroupMeetingGuestStatus.pending).length;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          side: BorderSide(color: p.border),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        meeting.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GroupMeetingPill(label: status, color: color),
                  ],
                ),
                Text(
                  [
                    ?meeting.type?.label,
                    meeting.isHost
                        ? 'Hosted by you'
                        : 'Hosted by ${meeting.host.name}',
                  ].join(' · '),
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                _line(
                  p,
                  Icons.schedule_rounded,
                  GroupMeetingFormat.when(meeting),
                ),
                _line(
                  p,
                  Icons.location_on_outlined,
                  meeting.place?.name ?? 'Place not chosen yet',
                ),
                _line(
                  p,
                  Icons.receipt_long_outlined,
                  GroupMeetingFormat.whoPays(meeting),
                ),
                _line(
                  p,
                  Icons.people_outline_rounded,
                  meeting.status.isActive && waiting > 0
                      ? '$going going, $waiting waiting'
                      : '$going going',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _line(PlannerPalette p, IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 4),
    child: Row(
      children: [
        Icon(icon, size: 16, color: AppColor.primaryBlue),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(color: p.textPrimary),
          ),
        ),
      ],
    ),
  );
}
