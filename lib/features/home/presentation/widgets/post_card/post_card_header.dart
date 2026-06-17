import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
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
  final VoidCallback? onShare;

  const PostCardHeader({
    super.key,
    required this.post,
    this.currentUserId,
    this.currentUserDisplayName,
    required this.onReport,
    required this.onBlock,
    this.onDelete,
    this.onEdit,
    this.onShare,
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
            Text(
              resolvedName.toUpperCase(),
              style: TextStyle(
                fontWeight: FontWeight.w500,
                color: AppColor.headingtext,
              ),
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              DateFormat('dd MMM yyyy, hh:mm a').format(post.timestamp),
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
              const PopupMenuItem(
                value: 'edit',
                child: Row(
                  children: [
                    Icon(Iconsax.edit, color: AppColor.primary, size: 20),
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
          }
          if (onShare != null) {
            items.add(
              const PopupMenuItem(
                value: 'share',
                child: Row(
                  children: [
                    Icon(
                      Icons.share_outlined,
                      color: AppColor.textSecondary,
                      size: 20,
                    ),
                    SizedBox(width: 12),
                    Text(
                      'Share Post',
                      style: TextStyle(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
          if (onDelete != null) {
            if (items.isNotEmpty) {
              items.add(const PopupMenuDivider(height: 1));
            }
            items.add(
              const PopupMenuItem(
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
            const PopupMenuItem(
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
            const PopupMenuItem(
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
        } else if (value == 'edit') {
          onEdit?.call();
        } else if (value == 'share') {
          onShare?.call();
        }
      },
    );
  }

  void _navigateToProfile(BuildContext context) {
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
        backgroundColor: AppColor.background,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: const Text(
          'Delete Post',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColor.textPrimary,
          ),
        ),
        content: const Text(
          'Are you sure you want to delete this post?',
          style: TextStyle(color: AppColor.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(
              'Cancel',
              style: TextStyle(
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              onDelete?.call();
            },
            style: TextButton.styleFrom(foregroundColor: AppColor.error),
            child: const Text(
              'Delete',
              style: TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
