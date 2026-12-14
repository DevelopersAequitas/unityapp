import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_gradient_background.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../../features/p2p_meetings/presentation/widgets/scheduled/schedule_p2p_meeting_sheet.dart';
import '../../../../features/peers/domain/entities/peer_entity.dart';
import '../../../../features/peers/domain/usecases/follow_user_usecase.dart';
import '../../../../features/peers/domain/usecases/get_member_profile_usecase.dart';
import '../../../../features/peers/domain/usecases/send_connection_request_usecase.dart';
import '../../../../features/peers/domain/usecases/unfollow_user_usecase.dart';
import '../../domain/entities/peer_profile_entity.dart';
import '../../domain/usecases/save_speed_networking_meeting_notes_usecase.dart';
import '../bloc/speed_networking_completed_cubit.dart';
import 'completed/speed_networking_completed_peer_card.dart';
import 'completed/speed_networking_summary_share_section.dart';
import 'completed/speed_networking_meeting_notes_sheet.dart';

class SpeedNetworkingCompletedView extends StatefulWidget {
  final String eventId;
  final String eventTitle;
  final String message;
  final int roundsCompleted;
  final List<PeerProfileEntity> interactedPeers;
  final int? qualifyingPeersCount;
  final int? lifeImpactEarned;
  final int? coinsEarned;
  final int? peersMetCount;
  final bool isLoadingSummary;
  final String? summaryError;
  final VoidCallback? onRetrySummary;
  final VoidCallback onExit;
  final GetMemberProfileUseCase? getMemberProfileUseCase;
  final SaveSpeedNetworkingMeetingNotesUseCase? saveMeetingNotesUseCase;
  final SendConnectionRequestUseCase? sendConnectionRequestUseCase;
  final FollowUserUseCase? followUserUseCase;
  final UnfollowUserUseCase? unfollowUserUseCase;

  const SpeedNetworkingCompletedView({
    super.key,
    this.eventId = '',
    this.eventTitle = 'Speed Networking',
    required this.message,
    required this.roundsCompleted,
    this.interactedPeers = const [],
    this.qualifyingPeersCount,
    this.lifeImpactEarned,
    this.coinsEarned,
    this.peersMetCount,
    this.isLoadingSummary = false,
    this.summaryError,
    this.onRetrySummary,
    required this.onExit,
    this.getMemberProfileUseCase,
    this.saveMeetingNotesUseCase,
    this.sendConnectionRequestUseCase,
    this.followUserUseCase,
    this.unfollowUserUseCase,
  });

  @override
  State<SpeedNetworkingCompletedView> createState() =>
      _SpeedNetworkingCompletedViewState();
}

class _SpeedNetworkingCompletedViewState
    extends State<SpeedNetworkingCompletedView> {
  late final SpeedNetworkingCompletedCubit _cubit;

  @override
  void initState() {
    super.initState();
    GetMemberProfileUseCase? profileUc = widget.getMemberProfileUseCase;
    SaveSpeedNetworkingMeetingNotesUseCase? notesUc =
        widget.saveMeetingNotesUseCase;
    SendConnectionRequestUseCase? connectUc =
        widget.sendConnectionRequestUseCase;
    FollowUserUseCase? followUc = widget.followUserUseCase;
    UnfollowUserUseCase? unfollowUc = widget.unfollowUserUseCase;
    try {
      profileUc ??= AppDependencies.instance.getMemberProfileUseCase;
    } catch (_) {}
    try {
      notesUc ??=
          AppDependencies.instance.saveSpeedNetworkingMeetingNotesUseCase;
    } catch (_) {}
    try {
      connectUc ??= AppDependencies.instance.sendConnectionRequestUseCase;
    } catch (_) {}
    try {
      followUc ??= AppDependencies.instance.followUserUseCase;
    } catch (_) {}
    try {
      unfollowUc ??= AppDependencies.instance.unfollowUserUseCase;
    } catch (_) {}

    _cubit = SpeedNetworkingCompletedCubit(
      eventId: widget.eventId,
      initialPeers: widget.interactedPeers,
      getMemberProfileUseCase: profileUc,
      saveMeetingNotesUseCase: notesUc,
      sendConnectionRequestUseCase: connectUc,
      followUserUseCase: followUc,
      unfollowUserUseCase: unfollowUc,
    );
  }

  @override
  void didUpdateWidget(covariant SpeedNetworkingCompletedView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.interactedPeers, widget.interactedPeers)) {
      _cubit.syncExternalPeers(widget.interactedPeers);
    }
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  String _formatCoins(int c) => c.toString().replaceAllMapped(
    RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
    (m) => '${m[1]},',
  );

  PeerEntity _toPeer(PeerProfileEntity p, String status) => PeerEntity(
    id: p.id,
    displayName: p.name,
    profilePhotoUrl: p.avatarUrl,
    designation: p.designation,
    companyName: p.company,
    city: p.city,
    category: p.industry,
    connectionStatus: status,
  );

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark
        ? AppColor.darkTextPrimary
        : AppColor.lightTextPrimary;
    final textSecondary = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;

    return BlocProvider<SpeedNetworkingCompletedCubit>.value(
      value: _cubit,
      child: AppGradientBackground(
        child: Scaffold(
          backgroundColor: AppColor.transparent,
          appBar: AppCommonBar(
            title: widget.eventTitle.isNotEmpty
                ? widget.eventTitle
                : 'Speed Networking',
            showBack: true,
            onBackTap: widget.onExit,
            showSearch: false,
            showChat: false,
            showNotifications: false,
            showProfile: false,
          ),
          body: SafeArea(
            top: false,
            child:
                BlocBuilder<
                  SpeedNetworkingCompletedCubit,
                  SpeedNetworkingCompletedState
                >(
                  builder: (context, state) {
                    final peers = state.peers;
                    final localQualifying = peers.isNotEmpty
                        ? peers.where((p) => p.isQualifiedForRewards).length
                        : (widget.qualifyingPeersCount ??
                              (widget.roundsCompleted > 0
                                  ? widget.roundsCompleted
                                  : 0));
                    final impactCount =
                        widget.lifeImpactEarned ?? localQualifying;
                    final coinsCount =
                        widget.coinsEarned ?? (localQualifying * 3000);
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: ResponsiveContainer(
                        maxWidth: 560,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SpeedNetworkingSummaryShareSection(
                              eventId: widget.eventId,
                              key: ValueKey(peers.isNotEmpty && localQualifying > 0),
                              meetingsCount: peers.isEmpty ? 0 : localQualifying,
                              impactCount: impactCount,
                              formattedCoins: _formatCoins(coinsCount),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Note: A minimum 2-minute connection is required to log a P2P meeting and earn Life Impact and Coins.',
                              style: AppTypography.bodySmall.copyWith(
                                color: textSecondary,
                                height: 1.35,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Peer to Peer Meetings (${peers.length})',
                              style: AppTypography.titleMedium.copyWith(
                                fontWeight: FontWeight.w500,
                                color: textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (widget.isLoadingSummary && peers.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(24),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColor.darkSurface
                                      : AppColor.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColor.darkBorder
                                        : AppColor.lightBorder,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.2,
                                        color: AppColor.primaryBlue,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Loading your meeting summary...',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodyLarge.copyWith(
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else if (widget.summaryError != null &&
                                peers.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColor.darkSurface
                                      : AppColor.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColor.darkBorder
                                        : AppColor.lightBorder,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    const Icon(
                                      Icons.error_outline_rounded,
                                      size: 24,
                                      color: AppColor.error,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      widget.summaryError!,
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodyLarge.copyWith(
                                        color: textSecondary,
                                      ),
                                    ),
                                    if (widget.onRetrySummary != null) ...[
                                      const SizedBox(height: 12),
                                      OutlinedButton.icon(
                                        onPressed: widget.onRetrySummary,
                                        icon: const Icon(
                                          Icons.refresh_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Retry Summary'),
                                      ),
                                    ],
                                  ],
                                ),
                              )
                            else if (peers.isEmpty)
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? AppColor.darkSurface
                                      : AppColor.white,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? AppColor.darkBorder
                                        : AppColor.lightBorder,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.people_outline,
                                      size: 24,
                                      color: textSecondary,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      'No peers recorded for this networking event yet.',
                                      textAlign: TextAlign.center,
                                      style: AppTypography.bodyLarge.copyWith(
                                        color: textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: peers.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (ctx, idx) =>
                                    _buildCard(ctx, peers[idx], state),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    PeerProfileEntity peer,
    SpeedNetworkingCompletedState state,
  ) {
    final s = peer.connectionStatus.toLowerCase();
    final isConnected = s == 'connected' || s == 'approved' || s == 'accepted';
    final isPending =
        s == 'pending' ||
        s == 'pending_sent' ||
        s == 'requested' ||
        state.requestedPeerIds.contains(peer.id);
    final isFollowing =
        state.followingPeerIds.contains(peer.id) || peer.isFollowing;
    final cubit = context.read<SpeedNetworkingCompletedCubit>();

    return SpeedNetworkingCompletedPeerCard(
      peer: peer,
      impactScore: peer.impactScore > 0
          ? peer.impactScore
          : (state.peerImpactScores[peer.id] ?? 0),
      meetingNotes:
          state.peerMeetingNotes[peer.id] ?? (peer.meetingNotes ?? ''),
      isConnected: isConnected,
      isRequested: isPending,
      isFollowing: isFollowing,
      onTapProfile: () => peer.id.isNotEmpty && !peer.id.startsWith('demo_')
          ? Navigator.pushNamed(
              context,
              AppRoutes.peerProfile,
              arguments: peer.id,
            )
          : AppSnackBar.showInfo(
              context,
              'Full profile is unavailable for demo peers.',
            ),
      onTapPrimaryAction: () async {
        if (isConnected) {
          ScheduleP2pMeetingSheet.show(
            context,
            initialPeer: _toPeer(peer, 'connected'),
            onSuccess: () => AppSnackBar.showSuccess(
              context,
              'Meeting invitation sent to ${peer.name}',
            ),
          );
          return;
        }
        if (isPending) return;
        await cubit.requestConnection(peer.id);
        if (context.mounted) {
          AppSnackBar.showSuccess(
            context,
            'Connection request sent to ${peer.name}',
          );
        }
      },
      onTapFollow: () async {
        final now = await cubit.toggleFollow(peer.id);
        if (context.mounted) {
          AppSnackBar.showInfo(
            context,
            now ? 'Following ${peer.name}' : 'Unfollowed ${peer.name}',
          );
        }
      },
      onTapMessage: () => peer.id.isNotEmpty && !peer.id.startsWith('demo_')
          ? Navigator.pushNamed(
              context,
              AppRoutes.directChat,
              arguments: {
                'peer_id': peer.id,
                'peer_name': peer.name,
                'peer_avatar': peer.avatarUrl,
              },
            )
          : AppSnackBar.showInfo(
              context,
              'Direct chat is unavailable for demo peers.',
            ),
      onTapGiveReferral: () => Navigator.of(context).pushNamed(
        AppRoutes.addReferral,
        arguments: _toPeer(peer, peer.connectionStatus),
      ),
      onTapMeetingNotes: () async {
        final notes = await SpeedNetworkingMeetingNotesSheet.show(
          context,
          peerName: peer.name,
          initialNotes:
              state.peerMeetingNotes[peer.id] ?? (peer.meetingNotes ?? ''),
        );
        if (notes != null && context.mounted) {
          await cubit.saveMeetingNotes(peer: peer, notes: notes);
          if (context.mounted)
            AppSnackBar.showSuccess(
              context,
              'Meeting notes saved for ${peer.name}.',
            );
        }
      },
    );
  }
}
