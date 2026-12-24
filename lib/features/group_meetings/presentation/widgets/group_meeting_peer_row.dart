import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_avatar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';

class GroupMeetingPeerRow extends StatelessWidget {
  final GroupMeetingPeerEntity peer;
  final String? note;
  final Widget? trailing;

  const GroupMeetingPeerRow({
    super.key,
    required this.peer,
    this.note,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final subtitle = note ?? peer.subtitle;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          AppAvatar(
            imageUrl: peer.photoUrl,
            name: peer.name,
            size: 48,
            isPro: peer.isPro,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  peer.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    // A note, such as a reason, is always shown in full.
                    maxLines: note == null ? 2 : null,
                    overflow: note == null ? TextOverflow.ellipsis : null,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          if (trailing != null) ...[const SizedBox(width: 8), trailing!],
        ],
      ),
    );
  }
}
