import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/primary_pill_button.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/group_meeting_entity.dart';
import '../../bloc/group_meeting_cubit.dart';
import '../../utils/group_meeting_format.dart';
import '../sheets/accept_sheet.dart';
import '../sheets/complete_group_meeting_sheet.dart';
import '../sheets/confirm_group_meeting_sheet.dart';
import '../sheets/confirm_step_dialog.dart';
import '../sheets/decline_sheet.dart';

/// The buttons at the bottom, for this viewer and this moment.
class MeetingActionBar extends StatelessWidget {
  final GroupMeetingEntity meeting;
  final bool isBusy;

  const MeetingActionBar({
    super.key,
    required this.meeting,
    required this.isBusy,
  });

  Future<void> _reply(BuildContext context, {required bool accept}) async {
    final cubit = context.read<GroupMeetingCubit>();
    final reply = accept
        ? await AcceptSheet.show(context, meeting)
        : await DeclineSheet.show(context, meeting);
    if (reply != null) cubit.reply(reply);
  }

  Future<void> _confirm(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final timeId = await ConfirmGroupMeetingSheet.show(context, meeting);
    if (timeId != null) cubit.confirm(timeId);
  }

  Future<void> _complete(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final outcome = await CompleteGroupMeetingSheet.show(context, meeting);
    if (outcome != null) cubit.complete(outcome);
  }

  Future<void> _cancel(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final confirmed = await confirmGroupMeetingStep(
      context,
      title: 'Cancel this group meeting?',
      message: 'Your guests will be told. This cannot be undone.',
      action: 'Cancel group meeting',
    );
    if (confirmed) cubit.cancel();
  }

  Future<void> _leave(BuildContext context) async {
    final cubit = context.read<GroupMeetingCubit>();
    final confirmed = await confirmGroupMeetingStep(
      context,
      title: 'Leave this group meeting?',
      message: 'The host will be told and can invite someone else.',
      action: 'Leave group meeting',
    );
    if (confirmed) cubit.leave();
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final canConfirm =
        meeting.isHost &&
        meeting.status == GroupMeetingStatus.open &&
        meeting.upcomingTimes.isNotEmpty;
    final hasAccepted = meeting.myStatus == GroupMeetingGuestStatus.accepted;
    final buttons = <Widget>[
      if (canConfirm) ...[
        if (meeting.blockers.isNotEmpty)
          Text(
            'Before you confirm: ${meeting.blockers.map(GroupMeetingFormat.blocker).join(', ')}.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        PrimaryPillButton(
          label: 'Confirm group meeting',
          showArrow: false,
          isLoading: isBusy,
          onPressed: meeting.blockers.isEmpty ? () => _confirm(context) : null,
        ),
      ],
      if (meeting.canComplete)
        PrimaryPillButton(
          label: 'Mark as met',
          showArrow: false,
          isLoading: isBusy,
          onPressed: () => _complete(context),
        ),
      if (meeting.canReply)
        PrimaryPillButton(
          label: hasAccepted ? 'Change my reply' : 'Accept invitation',
          showArrow: false,
          isLoading: isBusy,
          isOutlined: hasAccepted,
          onPressed: () => _reply(context, accept: true),
        ),
      if (meeting.canReply &&
          meeting.myStatus == GroupMeetingGuestStatus.pending)
        PrimaryPillButton(
          label: 'Decline',
          showArrow: false,
          isOutlined: true,
          onPressed: isBusy ? null : () => _reply(context, accept: false),
        ),
      if (meeting.canLeave)
        TextButton(
          onPressed: isBusy ? null : () => _leave(context),
          style: TextButton.styleFrom(foregroundColor: p.danger),
          child: const Text('Leave group meeting'),
        ),
      if (meeting.isHost && meeting.status.isActive)
        TextButton(
          onPressed: isBusy ? null : () => _cancel(context),
          style: TextButton.styleFrom(foregroundColor: p.danger),
          child: const Text('Cancel group meeting'),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Material(
      color: p.surface,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (index, button) in buttons.indexed) ...[
              if (index > 0) const SizedBox(height: 8),
              button,
            ],
          ],
        ),
      ),
    );
  }
}
