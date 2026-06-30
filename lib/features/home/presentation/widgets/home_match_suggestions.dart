import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/peers/presentation/screens/matches_screen.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/models/member_model.dart';
import 'package:unity/models/chat_models.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/widgets/peer_details_tile.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class HomeMatchSuggestions extends StatefulWidget {
  final int displayOffset;
  const HomeMatchSuggestions({super.key, this.displayOffset = 0});

  @override
  State<HomeMatchSuggestions> createState() => _HomeMatchSuggestionsState();
}

class _HomeMatchSuggestionsState extends State<HomeMatchSuggestions> {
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
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MemberProfileScreen(memberId: memberId),
      ),
    );
  }

  Future<void> _openChat(BuildContext context, String memberId) async {
    try {
      final chatService = ChatService();
      Chat chat;
      try {
        chat = await chatService.createOrGetChatWithUser(memberId);
      } catch (firstError) {
        debugPrint('[Chat-Retry] First attempt failed: $firstError. Retrying in 1 second...');
        await Future.delayed(const Duration(milliseconds: 1000));
        chat = await chatService.createOrGetChatWithUser(memberId);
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

  Widget _buildCustomActionButton({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: 32,
        height: 32,
        decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(child: Icon(icon, color: color, size: 15)),
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 120,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                width: 50,
                height: 12,
                decoration: BoxDecoration(
                  color: Colors.grey.shade200,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 170,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: 3, // Show 3 shimmer cards
            itemBuilder: (context, index) {
              return Container(
                width: 125,
                margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: AppColor.cardBorder.withValues(alpha: 0.4),
                    width: 1,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(6, 12, 6, 8),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ShimmerWidget(
                      child: CircleAvatar(
                        radius: 20,
                        backgroundColor: Colors.grey.shade200,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ShimmerWidget(
                      child: Container(
                        width: 80,
                        height: 10,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    ShimmerWidget(
                      child: Container(
                        width: 60,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    ShimmerWidget(
                      child: Container(
                        width: 40,
                        height: 8,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade200,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        ShimmerWidget(
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        ShimmerWidget(
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PeersBloc, PeersState>(
      builder: (context, state) {
        if (state is PeersLoading || state is PeersInitial) {
          return _buildShimmerLoading();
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
              shuffledMatches.add(match);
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
                    action: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildCustomActionButton(
                          icon: isConnected
                              ? Icons.check
                              : (isPending
                                    ? Icons.access_time_rounded
                                    : Iconsax.user_add),
                          color: isPending
                              ? AppColor.textTertiary
                              : (isConnected ? Colors.green : AppColor.primary),
                          bgColor: isPending
                              ? Colors.grey.shade100
                              : (isConnected
                                    ? Colors.green.withValues(alpha: 0.08)
                                    : AppColor.primary.withValues(alpha: 0.08)),
                          onTap: isConnected || isPending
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
                        ),
                        const SizedBox(height: 8),
                        _buildCustomActionButton(
                          icon: Iconsax.message,
                          color: AppColor.primary,
                          bgColor: AppColor.primary.withValues(alpha: 0.08),
                          onTap: () => _openChat(context, member.id),
                        ),
                      ],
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
