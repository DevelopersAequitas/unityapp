import 'package:flutter/material.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../../domain/entities/group_meeting_params.dart';
import '../group_meeting_billing_field.dart';
import 'ask_again_hint.dart';
import 'group_meeting_sheet.dart';

/// Changes who pays.
class EditBillingSheet extends StatefulWidget {
  final GroupMeetingEntity meeting;
  final GroupMeetingConfig config;

  const EditBillingSheet._({required this.meeting, required this.config});

  static Future<GroupMeetingChanges?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
    GroupMeetingConfig config,
  ) => GroupMeetingSheet.show<GroupMeetingChanges>(
    context,
    EditBillingSheet._(meeting: meeting, config: config),
  );

  @override
  State<EditBillingSheet> createState() => _EditBillingSheetState();
}

class _EditBillingSheetState extends State<EditBillingSheet> {
  late GroupMeetingBilling _billing = widget.meeting.billing;
  late List<String> _sponsorIds = widget.meeting.guests
      .where(
        (g) =>
            g.status.holdsSeat &&
            g.isSponsor &&
            g.sponsorStatus != GroupMeetingSponsorStatus.refused,
      )
      .map((g) => g.peer.id)
      .toList();

  @override
  Widget build(BuildContext context) {
    final ready =
        widget.config.billingModes.contains(_billing) &&
        (_billing != GroupMeetingBilling.members || _sponsorIds.isNotEmpty);
    return GroupMeetingSheet(
      title: 'Change who pays',
      children: [
        GroupMeetingBillingField(
          billing: _billing,
          sponsorIds: _sponsorIds,
          options: widget.config.billingModes,
          guests: widget.meeting.guests
              .where((g) => g.status.holdsSeat)
              .map((g) => g.peer)
              .toList(),
          onChanged: (billing, sponsorIds) => setState(() {
            _billing = billing;
            _sponsorIds = sponsorIds;
          }),
        ),
        const AskAgainHint(),
        const SizedBox(height: 16),
        PrimaryPillButton(
          label: 'Save',
          showArrow: false,
          onPressed: ready
              ? () => Navigator.pop(
                  context,
                  GroupMeetingChanges(
                    billing: _billing,
                    sponsorIds: _sponsorIds,
                  ),
                )
              : null,
        ),
      ],
    );
  }
}
