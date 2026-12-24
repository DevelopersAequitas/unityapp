import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../group_meetings/domain/entities/group_meeting_entity.dart';
import '../../../../group_meetings/presentation/bloc/home_group_meeting_cubit.dart';
import '../../../../group_meetings/presentation/utils/group_meeting_format.dart';
import '../../../../group_meetings/presentation/widgets/sheets/accept_sheet.dart';
import 'home_connect_card.dart';
import 'home_connect_parts.dart';

/// Group Meeting on Home: join an invitation, see the next one, or create one.
class HomeGroupMeetingCard extends StatelessWidget {
  const HomeGroupMeetingCard({super.key});

  /// Opens a page and shows what changed there afterwards.
  Future<void> _open(BuildContext context, String route, [String? id]) async {
    final cubit = context.read<HomeGroupMeetingCubit>();
    await Navigator.pushNamed(context, route, arguments: id);
    if (!cubit.isClosed) cubit.load();
  }

  Future<void> _join(BuildContext context, GroupMeetingEntity invited) async {
    if (!OfflineGuard.check(context, actionName: 'join')) return;
    final cubit = context.read<HomeGroupMeetingCubit>();
    final (meeting, loadError) = await cubit.latest(invited.id);
    if (!context.mounted) return;
    if (meeting == null) {
      if (loadError != null) AppSnackBar.showError(context, loadError);
      cubit.load();
      return;
    }
    // Cancelled, full or confirmed since Home was loaded: that page explains.
    if (!meeting.canReply) {
      _open(context, AppRoutes.groupMeeting, meeting.id);
      return;
    }
    final reply = await AcceptSheet.show(context, meeting);
    if (reply == null || cubit.isClosed) return;
    final (joined, error) = await cubit.reply(meeting.id, reply);
    if (!context.mounted) return;
    if (joined != null) {
      AppSnackBar.showSuccess(
        context,
        joined.status == GroupMeetingStatus.confirmed
            ? "You're in. See you there."
            : "You're in. We'll let you know when the host confirms.",
      );
      _open(context, AppRoutes.groupMeeting, joined.id);
    } else {
      if (error != null) AppSnackBar.showError(context, error);
      cubit.load();
    }
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<HomeGroupMeetingCubit, HomeGroupMeetingState>(
        builder: (context, state) {
          if (state.isLoading) return const HomeConnectPlaceholder();
          final meeting = state.meeting;
          final isInvited =
              meeting?.myStatus == GroupMeetingGuestStatus.pending;
          return HomeConnectCard(
            icon: HomeConnectIcon(
              background: AppColor.primaryBlue,
              child: Icon(
                GroupMeetingFormat.typeIcon(meeting?.type?.key),
                size: 16,
                color: AppColor.white,
              ),
            ),
            tag: meeting == null
                ? null
                : HomeConnectTag(
                    label: isInvited
                        ? 'Invited'
                        : GroupMeetingFormat.status(meeting.status).$1,
                    background: AppColor.primaryBlue,
                  ),
            feature: 'Group Meeting',
            title: meeting?.title ?? 'Meet Peers over a meal',
            detail: meeting == null
                ? 'Invite 2 or more Peers'
                : [
                    if (isInvited) meeting.host.name,
                    GroupMeetingFormat.when(meeting),
                  ].join(', '),
            action: meeting == null
                ? 'Create'
                : isInvited
                ? 'Join'
                : 'View',
            isBusy: state.isBusy,
            onAction: () => meeting == null
                ? _open(context, AppRoutes.createGroupMeeting)
                : isInvited
                ? _join(context, meeting)
                : _open(context, AppRoutes.groupMeeting, meeting.id),
            onOpen: () => _open(context, AppRoutes.groupMeetings),
          );
        },
      );
}
