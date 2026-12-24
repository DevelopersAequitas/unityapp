import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../utils/group_meeting_format.dart';
import 'table_surfaces.dart';

/// A table in the lists.
class TableCard extends StatelessWidget {
  final GroupMeetingEntity table;
  final VoidCallback onTap;

  const TableCard({super.key, required this.table, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final (status, color) = GroupMeetingFormat.status(table.status);
    final going = table.accepted.length + 1;
    final waiting = table.withStatus(GroupMeetingGuestStatus.pending).length;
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
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        table.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.titleSmall.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TablePill(label: status, color: color),
                  ],
                ),
                Text(
                  table.isHost
                      ? 'Hosted by you'
                      : 'Hosted by ${table.host.name}',
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                _line(
                  p,
                  Icons.schedule_rounded,
                  GroupMeetingFormat.when(table),
                ),
                _line(
                  p,
                  Icons.location_on_outlined,
                  table.place?.name ?? 'Place not chosen yet',
                ),
                _line(
                  p,
                  Icons.receipt_long_outlined,
                  GroupMeetingFormat.whoPays(table),
                ),
                _line(
                  p,
                  Icons.people_outline_rounded,
                  table.status.isActive && waiting > 0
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
        Icon(icon, size: 16, color: AppColor.primaryPink),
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
