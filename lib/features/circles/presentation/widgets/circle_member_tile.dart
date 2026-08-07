import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/circle_details/domain/entities/circle_details_entity.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_event.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/screen/chat_screen.dart';
import 'package:unity/services/chat_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/models/chat_models.dart';

class CircleMemberTile extends StatelessWidget {
  final CircleMemberEntity member;
  final VoidCallback? onTap;

  const CircleMemberTile({super.key, required this.member, this.onTap});

  @override
  Widget build(BuildContext context) {
    // Build the combined description text (Designation + Company + Subcategory)
    String descText = '';
    if (member.designation != null && member.designation!.trim().isNotEmpty) {
      descText += member.designation!.trim();
    }
    if (member.companyName != null && member.companyName!.trim().isNotEmpty) {
      if (descText.isNotEmpty) descText += ' at ';
      descText += member.companyName!.trim();
    }

    String? categoryClean;
    if (member.category != null && member.category!.isNotEmpty) {
      categoryClean = member.category!
          .split('\n')
          .map((path) {
            final parts = path
                .split(RegExp(r'\s*>\s*'))
                .map((e) => e.trim())
                .where((e) => e.isNotEmpty)
                .toList();
            if (parts.length >= 4) return parts[3];
            return parts.isNotEmpty ? parts.last : '';
          })
          .where((s) => s.isNotEmpty)
          .join(' | ');
    }
    if (categoryClean != null && categoryClean.isNotEmpty) {
      if (descText.isNotEmpty) descText += ', ';
      descText += categoryClean;
    }

    if (descText.isEmpty) {
      descText = 'Unity Member';
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withValues(alpha: 0.03),
        //     blurRadius: 12,
        //     offset: const Offset(0, 4),
        //   ),
        // ],
        // border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
      ),
      child: InkWell(
        onTap: onTap,
        // borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              UserStatusAvatar(
                userId: member.id,
                avatarUrl: member.avatar,
                userName: member.name,
                size: 56,
                showRank: false,
                backgroundColor: AppColor.primary,
                initialsTextColor: AppColor.background,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            member.name.toUpperCase(),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColor.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(
                          Icons.person,
                          color: AppColor.primary,
                          size: 16,
                        ),
                        const SizedBox(width: 2),
                        Text(
                          '${member.lifeImpactedCount ?? 0}',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColor.primary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    if (member.city != null && member.city!.isNotEmpty) ...[
                      Text(
                        member.city!,
                        style: TextStyle(
                          color: AppColor.textSecondary,
                          fontSize: 13,
                          fontWeight: FontWeight.w400,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                    ],
                    Text(
                      descText,
                      style: TextStyle(
                        color: AppColor.textSecondary,
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                      ),
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              BlocBuilder<PeersBloc, PeersState>(
                builder: (context, state) {
                  if (state is PeersLoaded) {
                    if (state.currentUserId == member.id) {
                      return const SizedBox.shrink();
                    }
                    final isConnected = state.connections.any(
                      (c) => c.id == member.id,
                    );
                    final isPending = state.sentRequests.any(
                      (r) => r.memberId == member.id,
                    );
                    final isFollowing = state.followedUserIds.contains(
                      member.id,
                    );

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildCircularButton(
                          icon: isConnected
                              ? Iconsax.message5
                              : (isPending
                                    ? Iconsax.timer
                                    : Icons.handshake_outlined),
                          color: AppColor.primary,
                          bgColor: AppColor.primary.withValues(alpha: 0.1),
                          onTap: isPending
                              ? null
                              : () async {
                                  if (isConnected) {
                                    _openChat(
                                      context,
                                      member.id,
                                      peerName: member.name,
                                      peerAvatarUrl: member.avatar,
                                    );
                                  } else {
                                    await AccessControlService.refreshFromServerIfPossible();
                                    if (AccessControlService.isFreePeer) {
                                      if (context.mounted) {
                                        await showSubscriptionBottomSheet(context);
                                      }
                                      return;
                                    }
                                    if (!context.mounted) return;
                                    context.read<ProfileBloc>().add(
                                      ConnectUserEvent(member.id),
                                    );
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Connection request sent',
                                        ),
                                      ),
                                    );
                                    context.read<PeersBloc>().add(
                                      SyncPeerStatusLocally(
                                        memberId: member.id,
                                        status: 'pending',
                                      ),
                                    );
                                  }
                                },
                        ),
                        const SizedBox(height: 8),
                        _buildCircularButton(
                          icon: isFollowing ? Icons.check_circle : Icons.person_add_outlined,
                          color: isFollowing ? Colors.white : const Color(0xFF8B5CF6),
                          bgColor: isFollowing ? const Color(0xFF8B5CF6) : const Color(0xFFF5F3FF),
                          onTap: () {
                            if (isFollowing) {
                              context.read<PeersBloc>().add(
                                UnfollowPeerEvent(member.id),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Unfollowed')),
                              );
                            } else {
                              context.read<PeersBloc>().add(
                                FollowPeerEvent(member.id),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Following')),
                              );
                            }
                          },
                        ),
                      ],
                    );
                  }
                  return const SizedBox.shrink();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCircularButton({
    required IconData icon,
    required Color color,
    required Color bgColor,
    required VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: Ink(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: bgColor, shape: BoxShape.circle),
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: Center(child: Icon(icon, color: color, size: 18)),
        ),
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
