import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/peer_details_tile.dart';

class HomeMatchSuggestions extends StatefulWidget {
  final int displayOffset;
  const HomeMatchSuggestions({super.key, this.displayOffset = 0});

  @override
  State<HomeMatchSuggestions> createState() => _HomeMatchSuggestionsState();
}

class _HomeMatchSuggestionsState extends State<HomeMatchSuggestions>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  static List<String>? _shuffledMatchIds;
  static final Set<String> _dismissedIds = {};

  void _navigateToMatches(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (newContext) => BlocProvider.value(
          value: context.read<PeersBloc>(),
          child: const MatchesScreen(),
        ),
      ),
    );
  }

  void _navigateToProfile(BuildContext context, String memberId) {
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
        builder: (context) => MemberProfileScreen(memberId: memberId),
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
      } catch (firstError) {
        debugPrint('[Chat-Retry] First attempt failed: $firstError. Retrying in 1 second...');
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

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return BlocBuilder<PeersBloc, PeersState>(
      builder: (context, state) {
        if (state is PeersLoading || state is PeersInitial) {
          return const SizedBox.shrink();
        }

        if (state is! PeersLoaded || state.matches.isEmpty) {
          return const SizedBox.shrink();
        }

        // Initialize shuffled IDs if not already done, or if matches list changed
        final currentMatchIds = state.matches.map((m) => m.id).toSet();
        if (_shuffledMatchIds == null ||
            _shuffledMatchIds!.length != state.matches.length ||
            !_shuffledMatchIds!.every((id) => currentMatchIds.contains(id))) {
          final listToShuffle = state.matches.map((m) => m.id).toList();
          listToShuffle.shuffle();
          _shuffledMatchIds = listToShuffle;
        }

        // Map back to MemberListItems in shuffled order
        final shuffledMatches = <MemberListItem>[];
        for (final id in _shuffledMatchIds!) {
          try {
            final match = state.matches.firstWhere((m) => m.id == id);
            if (!_dismissedIds.contains(id)) {
              final hasDetails = (match.companyName != null && match.companyName!.trim().isNotEmpty) ||
                  (match.city != null && match.city!.trim().isNotEmpty) ||
                  (match.designation != null && match.designation!.trim().isNotEmpty) ||
                  (match.category != null && match.category!.trim().isNotEmpty);
              if (hasDetails) {
                shuffledMatches.add(match);
              }
            }
          } catch (_) {}
        }

        if (shuffledMatches.length <= widget.displayOffset) {
          return const SizedBox.shrink();
        }
        final suggested = shuffledMatches
            .skip(widget.displayOffset)
            .take(5)
            .toList();
        if (suggested.isEmpty) return const SizedBox.shrink();
        final connectedIds = state.connections.map((c) => c.id).toSet();
        final sentRequestIds = state.sentRequests
            .map((c) => c.memberId)
            .toSet();

        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Suggested Matches',
                      style: AppTypography.headingMedium.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColor.textHeading,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _navigateToMatches(context),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(50, 20),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      child: Text(
                        'See All',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 0.5),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(vertical: 4),
                itemCount: suggested.length,
                itemBuilder: (context, index) {
                  final member = suggested[index];
                  final isConnected = connectedIds.contains(member.id);
                  final isPending = sentRequestIds.contains(member.id);
                  final isFollowing = state.followedUserIds.contains(member.id);

                  return PeerDetailsTile(
                    member: member,
                    isConnected: isConnected,
                    isFollowing: isFollowing,
                    onTap: () => _navigateToProfile(context, member.id),
                    showActionOnRight: true,
                    connectButtonText: isPending ? 'Requested' : null,
                    onConnectTap: isPending
                        ? null
                        : () async {
                            await AccessControlService.refreshFromServerIfPossible();
                            if (AccessControlService.isFreePeer) {
                              if (context.mounted) {
                                await showSubscriptionBottomSheet(
                                  context,
                                );
                              }
                              return;
                            }
                            if (!context.mounted) return;
                            context.read<ProfileBloc>().add(
                              ConnectUserEvent(member.id),
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Connection request sent'),
                              ),
                            );
                            context.read<PeersBloc>().add(
                              SyncPeerStatusLocally(
                                memberId: member.id,
                                status: 'pending',
                              ),
                            );
                          },
                    onMessageTap: () => _openChat(
                      context,
                      member.id,
                      peerName: member.displayName,
                      peerAvatarUrl: member.profilePhotoUrl,
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
            ],
          ),             
        );
      },
    );
  }
}
