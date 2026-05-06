import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class PostCommentsSection extends StatelessWidget {
  final List<CommentModel> comments;
  final bool isLoading;
  final String? currentUserId;
  final String? currentUserDisplayName;

  const PostCommentsSection({
    super.key,
    required this.comments,
    required this.isLoading,
    this.currentUserId,
    this.currentUserDisplayName,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(20.0),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (comments.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(40.0),
        child: Column(
          children: [
            Icon(Icons.comment_outlined, size: 48, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No comments yet',
              style: AppTypography.titleSmall.medium.withColor(Colors.grey.shade600),
            ),
            const SizedBox(height: 8),
            Text(
              'Be the first to comment!',
              style: AppTypography.body.withColor(Colors.grey.shade500),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Text(
              'Comments (${comments.length})',
              style: AppTypography.titleSmall.withColor(Colors.black),
            ),
          ),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: comments.length,
            itemBuilder: (context, index) {
              return _buildCommentItem(comments[index]);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCommentItem(CommentModel comment) {
    final isMe = currentUserId != null && comment.userId.isNotEmpty && comment.userId == currentUserId;
    
    String resolvedName = comment.userName;
    
    if (isMe) {
      resolvedName = (currentUserDisplayName != null && currentUserDisplayName!.trim().isNotEmpty)
          ? currentUserDisplayName!.trim()
          : 'You';
    } else if (comment.userName == 'Unknown User' || comment.userName.trim().isEmpty) {
      resolvedName = 'Member';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserStatusAvatar(
            userId: comment.userId,
            avatarUrl: comment.userAvatar,
            userName: resolvedName,
            size: 40,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        resolvedName,
                        style: AppTypography.listTitle.semiBold.withColor(Colors.black),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        comment.content,
                        style: AppTypography.body.withColor(Colors.black87).copyWith(height: 1.4),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 4.0),
                  child: Text(
                    comment.timeAgo,
                    style: AppTypography.caption.withColor(Colors.grey.shade600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
