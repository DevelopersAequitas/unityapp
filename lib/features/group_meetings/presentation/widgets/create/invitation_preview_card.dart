import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../utils/group_meeting_format.dart';

/// The top of the review: what the guests are being invited to.
class InvitationPreviewCard extends StatelessWidget {
  final GroupMeetingDraft draft;

  const InvitationPreviewCard({super.key, required this.draft});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final type = draft.type;
    final note = draft.note.trim();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.primaryBlue.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.primaryBlue.withValues(alpha: 0.24)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                GroupMeetingFormat.typeIcon(type?.key),
                size: 20,
                color: AppColor.primaryBlue,
              ),
              const SizedBox(width: 8),
              Text(
                type?.label ?? 'Group Meeting',
                style: AppTypography.bodySmall.copyWith(color: p.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            draft.title.trim(),
            style: AppTypography.titleLarge.copyWith(
              color: p.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              note,
              style: AppTypography.bodySmall.copyWith(color: p.textPrimary),
            ),
          ],
        ],
      ),
    );
  }
}
