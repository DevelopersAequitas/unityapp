import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';

class BookmarkedPeersScreen extends StatelessWidget {
  const BookmarkedPeersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: const SharedAppBar(
          titleText: 'BOOKMARKS',
          canShowBack: true,
          useRoundedCorners: false,
        ),
        body: BlocBuilder<PeersBloc, PeersState>(
          builder: (context, state) {
            if (state is! PeersLoaded) {
              return const Center(child: CircularProgressIndicator());
            }

            final bookmarkedPeers = state.discoverMembers.where((m) => m.isBookmark).toList();
            if (bookmarkedPeers.isEmpty) {
              return Center(
                child: Text(
                  'No bookmarks found',
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              );
            }

            final connectedIds = state.connections.map((c) => c.id).toSet();
            final sentIds = state.sentRequests.map((r) => r.memberId).toSet();
            final followedIds = state.followedUserIds;
            final currentUserId = state.currentUserId;

            return RefreshIndicator(
              color: AppColor.primary,
              onRefresh: () async {
                context.read<PeersBloc>().add(
                  const LoadPeersData(forceRefresh: true),
                );
              },
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                itemCount: bookmarkedPeers.length,
                itemBuilder: (context, index) {
                  final item = bookmarkedPeers[index];
                  final String memberId = item.id;
                  final isConnected = connectedIds.contains(memberId);
                  final isPending = sentIds.contains(memberId);
                  final isFollowing = followedIds.contains(memberId);

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12.0),
                    child: PeerDetailsTile(
                      member: item,
                      isConnected: isConnected,
                      isFollowing: isFollowing,
                      connectButtonText: isPending ? 'Requested' : null,
                      onTap: () {
                        if (currentUserId != null && memberId == currentUserId) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ProfileScreen(isOwnProfile: true),
                            ),
                          );
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => MemberProfileScreen(
                              memberId: memberId,
                              initialIsFollowing: isFollowing,
                              onConnectionStatusChanged: () {
                                context.read<PeersBloc>().add(
                                  const LoadPeersData(forceRefresh: true),
                                );
                              },
                            ),
                          ),
                        );
                      },
                      onConnectTap: isPending
                          ? null
                          : () async {
                              await AccessControlService.refreshFromServerIfPossible();
                              if (AccessControlService.isFreePeer) {
                                if (context.mounted) {
                                  await showSubscriptionBottomSheet(context);
                                }
                                return;
                              }
                              if (!context.mounted) return;
                              context.read<ProfileBloc>().add(
                                ConnectUserEvent(memberId),
                              );
                              AppSnackBar.show(
                                context,
                                message: 'Connection request sent',
                                type: SnackBarType.success,
                              );
                              context.read<PeersBloc>().add(
                                SyncPeerStatusLocally(
                                  memberId: memberId,
                                  status: 'pending',
                                ),
                              );
                            },
                    ),
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
