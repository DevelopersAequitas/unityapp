import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_bloc.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_event.dart';
import 'package:unity/features/geo_nearby/presentation/bloc/geo_nearby_state.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';


class NearbyPeersList extends StatelessWidget {
  final ScrollController? scrollController;

  const NearbyPeersList({super.key, this.scrollController});

  @override
  Widget build(BuildContext context) {
    // Watch PeersBloc to dynamically react to connections, requested, and followed updates
    final peersState = context.watch<PeersBloc>().state;
    Set<String> connectedIds = {};
    Set<String> sentRequestIds = {};
    Set<String> followedIds = {};
    if (peersState is PeersLoaded) {
      connectedIds = peersState.connections.map((c) => c.id).toSet();
      sentRequestIds = peersState.sentRequests.map((r) => r.memberId).toSet();
      followedIds = peersState.followedUserIds;
    }

    return Container(
      decoration: BoxDecoration(color: AppColor.background),
      child: Column(
        children: [
          BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
            builder: (context, state) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Nearby Peers',
                          style: AppTypography.title.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),

                      ],
                    ),
                  ),
                  const Divider(height: 1, thickness: 1),
                ],
              );
            },
          ),
          Expanded(
            child: BlocBuilder<GeoNearbyBloc, GeoNearbyState>(
              builder: (context, state) {
                if (state is GeoNearbyLoading) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (state is GeoNearbySuccess) {
                  // State 1: Peer Selected (Show Preview)
                  if (state.selectedPeer != null) {
                    return _buildPeerPreview(
                      context,
                      state,
                      state.selectedPeer!,
                    );
                  }

                  // State 3: Standard List
                  if (state.peers.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.people_outline,
                            size: 48,
                            color: AppColor.textTertiary.withValues(alpha: 0.5),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No nearby peers found',
                            style: AppTypography.body.copyWith(
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.only(bottom: 12),
                    itemCount: state.peers.length,
                    itemBuilder: (context, index) {
                      final peer = state.peers[index];
                      final memberId = peer.id;
                      final isConnected = connectedIds.contains(memberId);
                      final isPending = sentRequestIds.contains(memberId);

                      return PeerDetailsTile(
                        member: peer,
                        isConnected: isConnected,
                        isFollowing: followedIds.contains(memberId),
                        connectButtonText: isPending
                            ? 'Requested'
                            : (isConnected ? 'Message' : 'Connect'),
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
                                context.read<ProfileBloc>().add(ConnectUserEvent(memberId));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Connection request sent')),
                                );
                                context.read<PeersBloc>().add(
                                  SyncPeerStatusLocally(
                                    memberId: memberId,
                                    status: 'pending',
                                  ),
                                );
                              },
                        onMessageTap: isConnected
                            ? () => _openChat(
                                context,
                                memberId,
                                peerName: peer.displayName,
                                peerAvatarUrl: peer.profilePhotoUrl,
                              )
                            : null,
                        onFollowTap: () {
                          final isFollowing = followedIds.contains(memberId);
                          if (isFollowing) {
                            context.read<PeersBloc>().add(UnfollowPeerEvent(memberId));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Unfollowed')),
                            );
                          } else {
                            context.read<PeersBloc>().add(FollowPeerEvent(memberId));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Following')),
                            );
                          }
                        },
                        onTap: () {
                          context.read<GeoNearbyBloc>().add(
                            SelectPeerEvent(peer),
                          );
                        },
                      );
                    },
                  );
                }

                if (state is GeoNearbyError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        state.message,
                        style: AppTypography.body.copyWith(
                          color: AppColor.error,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPeerPreview(
    BuildContext context,
    GeoNearbySuccess state,
    GeoPeer peer,
  ) {
    return SingleChildScrollView(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(30),
                child: CachedNetworkImage(
                  imageUrl: peer.profilePhotoUrl ?? '',
                  width: 60,
                  height: 60,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    color: AppColor.primaryUltraLight,
                    child: Icon(
                      Icons.person,
                      size: 30,
                      color: AppColor.primary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            peer.displayName,
                            style: AppTypography.h4.bold,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Icon(
                          Icons.person,
                          color: AppColor.primary,
                          size: 18,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${peer.lifeImpactedCount ?? 0}',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      peer.companyName ?? 'Independent Professional',
                      style: AppTypography.bodyMedium.secondary.copyWith(fontSize: 12),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on,
                          size: 14,
                          color: AppColor.primary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${peer.distanceKm.toStringAsFixed(1)} KM away',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  context.read<GeoNearbyBloc>().add(
                    const SelectPeerEvent(null),
                  );
                },
                icon: Icon(
                  Icons.close,
                  color: AppColor.textTertiary,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    String? currentUserId;
                    try {
                      final peersState = context.read<PeersBloc>().state;
                      if (peersState is PeersLoaded) {
                        currentUserId = peersState.currentUserId;
                      }
                    } catch (_) {}
                    try {
                      if (currentUserId == null) {
                        final profileState = context.read<ProfileBloc>().state;
                        if (profileState is ProfileSuccess) {
                          currentUserId = profileState.profile.id;
                        }
                      }
                    } catch (_) {}

                    if (currentUserId != null && peer.id == currentUserId) {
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
                        builder: (context) =>
                            MemberProfileScreen(memberId: peer.id),
                      ),
                    );
                  },
                  icon: const Icon(Icons.person_outline, size: 18),
                  label: const Text(
                    'View Profile',
                    style: TextStyle(fontSize: 13),
                  ),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryPillButton(
                  onPressed: () async {
                    if (AccessControlService.isFreePeer) {
                      await showSubscriptionBottomSheet(context);
                      return;
                    }
                    if (state.userPosition == null) return;

                    final url =
                        'https://www.google.com/maps/dir/?api=1'
                        '&origin=${state.userPosition!.latitude},${state.userPosition!.longitude}'
                        '&destination=${peer.latitude},${peer.longitude}'
                        '&travelmode=driving';

                    if (await canLaunchUrl(Uri.parse(url))) {
                      await launchUrl(
                        Uri.parse(url),
                        mode: LaunchMode.externalApplication,
                      );
                    }
                  },
                  label: 'Get Directions',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openChat(
    BuildContext context,
    String memberId, {
    String? peerName,
    String? peerAvatarUrl,
  }) async {
    try {
      await AccessControlService.refreshFromServerIfPossible();
      if (AccessControlService.isFreePeer) {
        if (context.mounted) {
          await showSubscriptionBottomSheet(context);
        }
        return;
      }
      final chatService = ChatService();
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(memberId);
      } catch (_) {
        await Future.delayed(const Duration(milliseconds: 800));
        chat = await chatService.createOrGetChatWithUser(memberId);
      }
      // Patch otherUser with known avatar/name if API returned null
      if (chat.otherUser != null &&
          (chat.otherUser!.profilePhotoUrl == null ||
              chat.otherUser!.profilePhotoUrl!.isEmpty) &&
          (peerAvatarUrl != null && peerAvatarUrl.isNotEmpty)) {
        chat = chat.copyWith(
          otherUser: chat.otherUser!.copyWith(
            profilePhotoUrl: peerAvatarUrl,
            displayName: peerName ?? chat.otherUser!.displayName,
          ),
        );
      } else if (chat.otherUser == null &&
          (peerName != null || peerAvatarUrl != null)) {
        chat = chat.copyWith(
          otherUser: ChatUser(
            id: memberId,
            displayName: peerName ?? '',
            profilePhotoUrl: peerAvatarUrl,
          ),
        );
      }
      if (context.mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ChatScreen(chat: chat)),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error opening chat: $e')));
      }
    }
  }
}
