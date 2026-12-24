import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_draft.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../utils/group_meeting_format.dart';
import 'create_step_page.dart';
import 'invitation_preview_card.dart';

/// Step 5: everything on one page, each part one tap away from a change.
class CreateReviewStep extends StatelessWidget {
  final GroupMeetingDraft draft;
  final ValueChanged<GroupMeetingStep> onEdit;

  const CreateReviewStep({
    super.key,
    required this.draft,
    required this.onEdit,
  });

  String get _payer {
    if (draft.billing != GroupMeetingBilling.members) {
      return GroupMeetingFormat.billing(draft.billing);
    }
    final names = draft.guests
        .where((g) => draft.sponsorIds.contains(g.id))
        .map((g) => g.name);
    return '${names.join(', ')}, if they agree';
  }

  @override
  Widget build(BuildContext context) => CreateStepPage(
    question: 'Ready to invite?',
    help: 'Each guest gets a chat message and a notification.',
    children: [
      InkWell(
        onTap: () => onEdit(GroupMeetingStep.occasion),
        borderRadius: BorderRadius.circular(16),
        child: InvitationPreviewCard(draft: draft),
      ),
      const SizedBox(height: 12),
      _Row(
        icon: Icons.people_outline_rounded,
        label: 'Guests',
        value: draft.guests.map((g) => g.name).join(', '),
        onTap: () => onEdit(GroupMeetingStep.guests),
      ),
      _Row(
        icon: Icons.schedule_outlined,
        label: 'When',
        value: draft.times.map(GroupMeetingFormat.dateTime).join('\n'),
        onTap: () => onEdit(GroupMeetingStep.schedule),
      ),
      _Row(
        icon: Icons.location_on_outlined,
        label: 'Where',
        value: draft.place?.name ?? 'To be decided',
        onTap: () => onEdit(GroupMeetingStep.schedule),
      ),
      _Row(
        icon: Icons.receipt_long_outlined,
        label: 'Who pays',
        value: _payer,
        onTap: () => onEdit(GroupMeetingStep.payment),
      ),
    ],
  );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _Row({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: p.textSecondary),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                  Text(
                    value,
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Edit',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.primaryBlue,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
