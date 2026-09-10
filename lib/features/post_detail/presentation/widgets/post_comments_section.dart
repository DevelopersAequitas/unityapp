import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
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

    final city = comment.resolvedCity;
    final designation = comment.resolvedDesignation;
    final business = comment.resolvedCompanyName;
    final category = comment.resolvedCategory;
    final impactScore = comment.resolvedImpactScore;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserStatusAvatar(
            userId: comment.userId,
            avatarUrl: comment.userAvatar,
            userName: resolvedName,
            size: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 1. Name & Impact score
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        resolvedName,
                        style: AppTypography.listTitle.semiBold.withColor(Colors.black),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (AppConfigService.instance.isFeatureEnabled('impact_score') && impactScore > 0) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.person, size: 12, color: AppColor.primary),
                      const SizedBox(width: 2),
                      Text(
                        '$impactScore',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColor.primary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),

                // 2. City
                if (city != null && city.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      const Icon(
                        Iconsax.location,
                        size: 11,
                        color: Color(0xFF64748B),
                      ),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          city.trim(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],

                // 3. Designation
                if (designation != null && designation.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    designation.trim(),
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                // 4. Business
                if (business != null && business.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    business.trim(),
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColor.primary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                // 5. Category
                if (category != null && category.trim().isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    category.trim(),
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: Color(0xFF64748B),
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],

                const SizedBox(height: 6),

                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    comment.content,
                    style: AppTypography.body.withColor(Colors.black87).copyWith(height: 1.4),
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
