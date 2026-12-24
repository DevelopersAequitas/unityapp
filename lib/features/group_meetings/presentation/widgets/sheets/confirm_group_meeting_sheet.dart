import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_surfaces.dart';
import 'group_meeting_sheet.dart';

/// Picks the final time. Returns its ID.
class ConfirmGroupMeetingSheet extends StatefulWidget {
  final GroupMeetingEntity meeting;

  const ConfirmGroupMeetingSheet._({required this.meeting});

  static Future<String?> show(
    BuildContext context,
    GroupMeetingEntity meeting,
  ) => GroupMeetingSheet.show<String>(
    context,
    ConfirmGroupMeetingSheet._(meeting: meeting),
  );

  @override
  State<ConfirmGroupMeetingSheet> createState() =>
      _ConfirmGroupMeetingSheetState();
}

class _ConfirmGroupMeetingSheetState extends State<ConfirmGroupMeetingSheet> {
  late GroupMeetingTimeEntity _time = widget.meeting.upcomingTimes.reduce(
    (a, b) => b.availableUserIds.length > a.availableUserIds.length ? b : a,
  );

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final accepted = widget.meeting.accepted;
    final cannot = accepted
        .where((g) => !_time.availableUserIds.contains(g.peer.id))
        .map((g) => g.peer.name)
        .toList();
    final waiting = widget.meeting
        .withStatus(GroupMeetingGuestStatus.pending)
        .length;
    final hint = AppTypography.bodySmall.copyWith(color: p.textSecondary);
    return GroupMeetingSheet(
      title: 'Confirm the group meeting',
      children: [
        for (final time in widget.meeting.upcomingTimes)
          GroupMeetingOption(
            label: GroupMeetingFormat.dateTime(time.startsAt),
            hint:
                '${time.availableUserIds.length} of ${accepted.length} guests can come',
            selected: time.id == _time.id,
            onTap: () => setState(() => _time = time),
          ),
        if (cannot.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              "${cannot.join(', ')} can't make this time.",
              style: hint,
            ),
          ),
        if (waiting > 0)
          Text(
            waiting == 1
                ? 'One invitation without a reply will close.'
                : '$waiting invitations without a reply will close.',
            style: hint,
          ),
        const SizedBox(height: 16),
        PrimaryPillButton(
          label: 'Confirm group meeting',
          showArrow: false,
          onPressed: () => Navigator.pop(context, _time.id),
        ),
      ],
    );
  }
}
