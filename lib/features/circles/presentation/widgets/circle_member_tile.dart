import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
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
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class CircleMemberTile extends StatelessWidget {
  final CircleMemberEntity member;
  final VoidCallback? onTap;

  const CircleMemberTile({super.key, required this.member, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            UserStatusAvatar(
              userId: member.id,
              avatarUrl: member.avatar,
              userName: member.name,
              size: 52,
              showRank: false,
              backgroundColor: AppColor.primary,
              initialsTextColor: AppColor.background,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.name.toUpperCase(),
                    style: AppTypography.bodyMedium.semiBold.copyWith(
                      color: AppColor.textPrimary,
                      letterSpacing: 0.5,
                      fontSize: 14,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  if (member.companyName != null &&
                      member.companyName!.isNotEmpty)
                    _buildIconRow(
                      member.companyName!,
                      fontWeight: FontWeight.w500,
                    ),
                  if (member.designation != null &&
                      member.designation!.isNotEmpty)
                    _buildIconRow(member.designation!),
                  if (member.category != null && member.category!.isNotEmpty)
                    _buildIconRow(member.category!),
                  if (member.city != null && member.city!.isNotEmpty)
                    _buildIconRow(member.city!),
                ],
              ),
            ),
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
                  final isFollowing = state.followedUserIds.contains(member.id);

                  return _buildPeerActions(
                    context,
                    memberId: member.id,
                    isConnected: isConnected,
                    isPending: isPending,
                    isFollowing: isFollowing,
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPeerActions(
    BuildContext context, {
    required String memberId,
    required bool isConnected,
    required bool isPending,
    required bool isFollowing,
  }) {
    if (isConnected) {
      return IconButton(
        icon: const Icon(Iconsax.message5, size: 22),
        color: AppColor.primary,
        tooltip: 'Message',
        constraints: const BoxConstraints(),
        padding: const EdgeInsets.all(6),
        onPressed: () => _openChat(context, memberId),
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(
            isPending ? Iconsax.timer : Icons.handshake_outlined,
            size: 22,
          ),
          color: isPending ? AppColor.textSecondary : AppColor.primary,
          tooltip: isPending ? 'Request Sent' : 'Connect',
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
          onPressed: isPending
              ? null
              : () {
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
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: Icon(
            isFollowing ? Iconsax.user_tick : Iconsax.user_add,
            size: 22,
          ),
          color: isFollowing ? Colors.green : AppColor.primaryLight,
          tooltip: isFollowing ? 'Following' : 'Follow',
          constraints: const BoxConstraints(),
          padding: const EdgeInsets.all(6),
          onPressed: () {
            if (isFollowing) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('You are already following this user'),
                ),
              );
              return;
            }
            context.read<PeersBloc>().add(FollowPeerEvent(memberId));
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Following')));
          },
        ),
      ],
    );
  }

  Future<void> _openChat(BuildContext context, String memberId) async {
    try {
      final chatService = ChatService();
      final chat = await chatService.createOrGetChatWithUser(memberId);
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

  Widget _buildIconRow(String text, {FontWeight? fontWeight}) {
    return Padding(
      padding: const EdgeInsets.only(top: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              text,
              style: AppTypography.captionSmall.copyWith(
                color: AppColor.textBody,
                fontSize: 13,
                fontWeight: fontWeight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
