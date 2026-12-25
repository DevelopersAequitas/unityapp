import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/widgets/app_snack_bar.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../group_meetings/presentation/utils/group_meeting_format.dart';
import '../../../../peers_talk/domain/entities/discussion_room_entity.dart';
import '../../../../peers_talk/presentation/bloc/discussion_action_state.dart';
import '../../../../peers_talk/presentation/bloc/discussion_highlight_cubit.dart';
import '../../../../peers_talk/presentation/peers_talk.dart';
import '../../../../peers_talk/presentation/widgets/room_title_waveform.dart';
import 'home_connect_card.dart';
import 'home_connect_parts.dart';

/// Group Discussion on Home: join what is live, or be reminded of the next one.
class HomeDiscussionCard extends StatelessWidget {
  const HomeDiscussionCard({super.key});

  void _onEffect(BuildContext context, DiscussionEffect? effect) {
    switch (effect) {
      case DiscussionEnteredEffect():
        PeersTalkEntry.openLive(context);
      case DiscussionDetailsEffect(:final room):
        PeersTalkEntry.openRoom(context, room.id);
      case DiscussionMessageEffect(:final message):
        AppSnackBar.showInfo(context, message);
      case DiscussionChangedEffect():
        AppSnackBar.showSuccess(context, "We'll remind you before it starts.");
      case DiscussionCreatedEffect() || null:
        break;
    }
  }

  Future<void> _join(BuildContext context, DiscussionRoomEntity room) async {
    if (!OfflineGuard.check(context, actionName: 'join')) return;
    final effect = await context.read<DiscussionHighlightCubit>().join(room);
    if (context.mounted) _onEffect(context, effect);
  }

  Future<void> _remind(BuildContext context, DiscussionRoomEntity room) async {
    if (!OfflineGuard.check(context, actionName: 'set a reminder')) return;
    final effect = await context.read<DiscussionHighlightCubit>().remind(room);
    if (context.mounted) _onEffect(context, effect);
  }

  static String _detail(DiscussionRoomEntity? room) {
    final startsAt = room?.startsAt;
    final host = room?.host;
    if (room == null) return 'Listen in or start your own';
    final people = room.isLive ? room.peopleCount : 0;
    if (room.isGlobal) {
      return people > 0 ? '$people here now' : 'Open to all Peers';
    }
    if (!room.isLive && startsAt != null) {
      return GroupMeetingFormat.dateTime(startsAt);
    }
    return host == null ? 'Open now' : 'By ${host.name}';
  }

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<DiscussionHighlightCubit, DiscussionHighlightState>(
        builder: (context, state) {
          if (state.isLoading) return const HomeConnectPlaceholder();
          final room = state.highlights?.best(DateTime.now());
          // Open Mic can stay open with nobody in it.
          final isLive =
              room != null &&
              room.isLive &&
              (!room.isGlobal || room.peopleCount > 0);
          final canJoin = room?.isOpen == true;
          final canRemind =
              room != null &&
              !canJoin &&
              !room.hasReminder &&
              room.can('reminder');
          return HomeConnectCard(
            isFilled: true,
            icon: _Icon(isLive: isLive),
            tag: isLive
                ? const HomeConnectTag(
                    label: 'Live',
                    background: AppColor.primaryPink,
                  )
                : room?.startsAt != null
                ? HomeConnectTag(
                    label: 'Coming up',
                    background: AppColor.white.withValues(alpha: 0.16),
                  )
                : null,
            feature: 'Group Discussion',
            title: room?.title ?? 'Talk live with Peers',
            detail: _detail(room),
            action: canJoin
                ? 'Join now'
                : canRemind
                ? 'Remind me'
                : 'View',
            isBusy: state.isBusy,
            onAction: () => canJoin
                ? _join(context, room!)
                : canRemind
                ? _remind(context, room)
                : room == null || room.isGlobal
                ? PeersTalkEntry.open(context)
                : PeersTalkEntry.openRoom(context, room.id),
            onOpen: () => PeersTalkEntry.open(context),
          );
        },
      );
}

/// Sound waves that move only while people are talking.
class _Icon extends StatelessWidget {
  final bool isLive;

  const _Icon({required this.isLive});

  @override
  Widget build(BuildContext context) => HomeConnectIcon(
    background: AppColor.primaryBlue,
    child: isLive && !MediaQuery.disableAnimationsOf(context)
        ? const SizedBox.square(
            dimension: 16,
            child: FittedBox(child: RoomTitleWaveform()),
          )
        : const Icon(Icons.graphic_eq_rounded, size: 16, color: AppColor.white),
  );
}
