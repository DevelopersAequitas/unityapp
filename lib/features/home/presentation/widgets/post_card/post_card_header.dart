import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/avatar/app_avatar_sizes.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class PostCardHeader extends StatelessWidget {
  final PostModel post;
  final String? currentUserId;
  final String? currentUserDisplayName;
  final VoidCallback onReport;
  final VoidCallback onBlock;
  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  const PostCardHeader({
    super.key,
    required this.post,
    this.currentUserId,
    this.currentUserDisplayName,
    required this.onReport,
    required this.onBlock,
    this.onDelete,
    this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, top: 8, right: 0, bottom: 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildAvatar(context),
          const SizedBox(width: 12),
          _buildUserInfo(context),
          _buildMoreOptions(context),
        ],
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final isMe = currentUserId != null && post.userId == currentUserId;
    final resolvedName =
        (post.userName == 'Unknown User' || post.userName.trim().isEmpty) &&
            isMe
        ? (currentUserDisplayName ?? 'You')
        : post.userName;

    return InkWell(
      onTap: () => _navigateToProfile(context),
      borderRadius: BorderRadius.circular(AppAvatarSizes.medium),
      child: UserStatusAvatar(
        userId: post.userId,
        avatarUrl: post.userAvatar,
        userName: resolvedName,
        medalRank: post.medalRank,
        size: AppAvatarSizes.getDiameter(AppAvatarSizes.medium),
      ),
    );
  }

  Widget _buildUserInfo(BuildContext context) {
    final isMe = currentUserId != null && post.userId == currentUserId;
    final resolvedName =
        (post.userName == 'Unknown User' || post.userName.trim().isEmpty) &&
            isMe
        ? (currentUserDisplayName ?? 'You')
        : post.userName;

    return Expanded(
      child: InkWell(
        onTap: () => _navigateToProfile(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    resolvedName.toUpperCase(),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: AppColor.textHeading,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (post.isVerifiedPeer) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColor.infoLight,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: AppColor.info.withValues(alpha: 0.3),
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.verified,
                          size: 11,
                          color: AppColor.info,
                        ),
                        const SizedBox(width: 2.5),
                        Text(
                          'VERIFIED',
                          style: TextStyle(
                            color: AppColor.info,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 2),
            Text(
              DateFormat('dd MMM yyyy, hh:mm a').format(post.timestamp.toLocal()),
              style: TextStyle(color: Colors.grey.shade700, fontSize: 11),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMoreOptions(BuildContext context) {
    return PopupMenuButton<String>(
      color: Colors.white,
      surfaceTintColor: Colors.white,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColor.borderLight, width: 1),
      ),
      padding: EdgeInsets.zero,
      icon: const Icon(Iconsax.more, color: Colors.grey),
      itemBuilder: (context) {
        final isOwnPost = currentUserId != null && post.userId == currentUserId;
        final items = <PopupMenuEntry<String>>[];

        if (isOwnPost) {
          if (onEdit != null) {
            items.add(
              PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Iconsax.edit, color: AppColor.textPrimary, size: 20),
                    SizedBox(width: 12),
                    Text(
                      'Edit Post',
                      style: TextStyle(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
            if (onDelete != null) {
              items.add(const PopupMenuDivider(height: 1));
            }
          }
          if (onDelete != null) {
            items.add(
              PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Iconsax.trash, color: AppColor.error, size: 20),
                    SizedBox(width: 12),
                    Text(
                      'Delete Post',
                      style: TextStyle(
                        color: AppColor.error,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        }

        if (!isOwnPost) {
          items.add(
            PopupMenuItem(
              value: 'report',
              child: Row(
                children: [
                  Icon(Iconsax.flag, size: 20, color: AppColor.textSecondary),
                  SizedBox(width: 12),
                  Text(
                    'Report Post',
                    style: TextStyle(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
          items.add(const PopupMenuDivider(height: 1));
          items.add(
            PopupMenuItem(
              value: 'block',
              child: Row(
                children: [
                  Icon(Iconsax.close_circle, size: 20, color: AppColor.error),
                  SizedBox(width: 12),
                  Text(
                    'Block User',
                    style: TextStyle(
                      color: AppColor.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        return items;
      },
      onSelected: (value) {
        if (value == 'report') {
          onReport();
        } else if (value == 'block') {
          onBlock();
        } else if (value == 'delete') {
          _showDeleteConfirmation(context);
        } else if (value == 'edit' && onEdit != null) {
          onEdit!();
        }
      },
    );
  }

  void _navigateToProfile(BuildContext context) {
    final cleanName = post.userName.toLowerCase().replaceAll(RegExp(r'\s+'), '');
    if (cleanName.contains('peersglobal')) {
      return;
    }

    if (currentUserId != null && post.userId == currentUserId) {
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
        builder: (context) => MemberProfileScreen(memberId: post.userId),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Post'),
        content: const Text('Are you sure you want to delete this post?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onDelete?.call();
            },
            style: TextButton.styleFrom(foregroundColor: AppColor.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}
