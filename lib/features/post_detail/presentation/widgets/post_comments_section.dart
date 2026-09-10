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

    final cityLabel = comment.resolvedCityLabel;
    final designation = comment.resolvedDesignation;
    final business = comment.resolvedCompanyName;
    final category = comment.resolvedCategory;
    final impactScore = comment.resolvedImpactScore;
    final isVerified = comment.resolvedIsVerified;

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
                // 1. Peer Name, Verified Badge & Impact score
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        resolvedName.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isVerified) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(100),
                          border: Border.all(
                            color: AppColor.primary.withValues(alpha: 0.25),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.verified,
                              size: 10,
                              color: AppColor.primary,
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'VERIFIED',
                              style: TextStyle(
                                fontSize: 8.5,
                                fontWeight: FontWeight.w700,
                                color: AppColor.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (AppConfigService.instance.isFeatureEnabled('impact_score') && impactScore > 0) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.amber.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Iconsax.coin,
                              size: 11,
                              color: Color(0xFFD97706),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              '$impactScore',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Color(0xFFB45309),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),

                // 2. City & Designation Side-by-Side
                if ((cityLabel != null && cityLabel.trim().isNotEmpty) ||
                    (designation != null && designation.trim().isNotEmpty)) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (cityLabel != null && cityLabel.trim().isNotEmpty) ...[
                        const Icon(
                          Iconsax.location,
                          size: 11.5,
                          color: Color(0xFF64748B),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            cityLabel.trim(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF475569),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      if (cityLabel != null &&
                          cityLabel.trim().isNotEmpty &&
                          designation != null &&
                          designation.trim().isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Container(
                            width: 3.5,
                            height: 3.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                      if (designation != null && designation.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            designation.trim(),
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF1E293B),
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],

                // 3. Business & Category Side-by-Side
                if ((business != null && business.trim().isNotEmpty) ||
                    (category != null && category.trim().isNotEmpty)) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      if (business != null && business.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            business.trim(),
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColor.primary,
                              fontWeight: FontWeight.w600,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      if (business != null &&
                          business.trim().isNotEmpty &&
                          category != null &&
                          category.trim().isNotEmpty) ...[
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 5),
                          child: Container(
                            width: 3.5,
                            height: 3.5,
                            decoration: const BoxDecoration(
                              color: Color(0xFF94A3B8),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ],
                      if (category != null && category.trim().isNotEmpty) ...[
                        Flexible(
                          child: Text(
                            category.trim(),
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ],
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
