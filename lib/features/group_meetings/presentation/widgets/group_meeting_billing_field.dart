import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../domain/entities/group_meeting_entity.dart';
import '../utils/group_meeting_format.dart';
import 'group_meeting_surfaces.dart';

/// Who pays, and the sponsors among [guests] when members do.
class GroupMeetingBillingField extends StatelessWidget {
  final GroupMeetingBilling billing;
  final List<String> sponsorIds;
  final List<GroupMeetingPeerEntity> guests;
  final List<GroupMeetingBilling> options;
  final void Function(GroupMeetingBilling billing, List<String> sponsorIds)
  onChanged;

  const GroupMeetingBillingField({
    super.key,
    required this.billing,
    required this.sponsorIds,
    required this.guests,
    required this.options,
    required this.onChanged,
  });

  void _toggle(String id) => onChanged(
    billing,
    sponsorIds.contains(id)
        ? sponsorIds.where((s) => s != id).toList()
        : [...sponsorIds, id],
  );

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final option in options)
          GroupMeetingOption(
            label: GroupMeetingFormat.billing(option),
            hint: GroupMeetingFormat.billingHint(option),
            selected: option == billing,
            onTap: () => onChanged(option, const []),
          ),
        if (billing == GroupMeetingBilling.members) ...[
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 8),
            child: Text(
              guests.isEmpty
                  ? 'Select your Peers first, then choose who sponsors.'
                  : 'Who will you ask to sponsor?',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ),
          for (final guest in guests)
            GroupMeetingOption(
              label: guest.name,
              selected: sponsorIds.contains(guest.id),
              multiple: true,
              onTap: () => _toggle(guest.id),
            ),
        ],
      ],
    );
  }
}
