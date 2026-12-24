import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../bloc/group_meeting_cubit.dart';
import '../../utils/group_meeting_actions.dart';
import '../../utils/group_meeting_format.dart';
import '../group_meeting_surfaces.dart';
import '../sheets/confirm_step_dialog.dart';

/// The host and every guest, with their replies.
class MeetingGuestsSection extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final bool canEdit;

  const MeetingGuestsSection({
    super.key,
    required this.meeting,
    required this.canEdit,
  });

  Future<void> _invite(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final config = await cubit.config();
    if (!context.mounted) return;
    final peers = await GroupMeetingActions.pickPeers(
      context,
      limit: meeting.openSeats,
      canInviteFreePeers: config.canInviteFreePeers,
      excludedIds: {
        for (final guest in meeting.guests)
          if (guest.status.holdsSeat) guest.peer.id,
      },
    );
    if (peers != null && peers.isNotEmpty) {
      cubit.invite(peers.map((p) => p.id).toList());
    }
  }

  @override
  Widget build(BuildContext context) => GroupMeetingSection(
    title: 'Who is invited',
    actionLabel: canEdit && meeting.openSeats > 0
        ? 'Invite Peers (${meeting.openSeats} open)'
        : null,
    onAction: () => _invite(context),
    child: Column(
      children: [
        GroupMeetingPeerRow(
          peer: meeting.host,
          trailing: const GroupMeetingPill(
            label: 'Host',
            color: AppColor.primaryBlue,
          ),
        ),
        for (final guest in meeting.guests)
          _GuestRow(meeting: meeting, guest: guest, canRemove: canEdit),
      ],
    ),
  );
}

class _GuestRow extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final GroupMeetingGuestEntity guest;
  final bool canRemove;

  const _GuestRow({
    required this.meeting,
    required this.guest,
    required this.canRemove,
  });

  String? get _note {
    final sponsor = switch (guest.sponsorStatus) {
      GroupMeetingSponsorStatus.none => null,
      GroupMeetingSponsorStatus.asked => 'Asked to sponsor',
      GroupMeetingSponsorStatus.agreed => 'Sponsor',
      GroupMeetingSponsorStatus.refused => "Won't sponsor",
    };
    final declined = guest.status == GroupMeetingGuestStatus.declined;
    final reply = guest.replyNote == null
        ? null
        : declined
        ? 'Reason: ${guest.replyNote}'
        : '"${guest.replyNote}"';
    final parts = [guest.choice?.label, sponsor, reply].nonNulls;
    return parts.isEmpty ? null : parts.join(' · ');
  }

  Future<void> _remove(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final confirmed = await confirmGroupMeetingStep(
      context,
      title: 'Remove ${guest.peer.name}?',
      message:
          'They are taken off the guest list and can no longer see this group meeting.',
      action: 'Remove',
    );
    if (confirmed) cubit.removeGuest(guest.peer.id);
  }

  @override
  Widget build(BuildContext context) {
    final (
      label,
      color,
    ) = meeting.status == GroupMeetingStatus.completed && guest.attended != null
        ? (guest.attended!
              ? ('Came', AppColor.success)
              : ('Missed', AppColor.warning))
        : GroupMeetingFormat.guestStatus(guest.status);
    return GroupMeetingPeerRow(
      peer: guest.peer,
      note: _note,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GroupMeetingPill(label: label, color: color),
          if (canRemove && guest.status.holdsSeat)
            IconButton(
              tooltip: 'Remove ${guest.peer.name}',
              visualDensity: VisualDensity.compact,
              icon: Icon(
                Icons.close_rounded,
                size: 20,
                color: PlannerPalette.of(context).textSecondary,
              ),
              onPressed: () => _remove(context),
            ),
        ],
      ),
    );
  }
}
