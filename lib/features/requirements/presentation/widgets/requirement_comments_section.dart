import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/user_status_avatar.dart';

class RequirementCommentsSection extends StatelessWidget {
  final List<CommentModel> comments;
  final TextEditingController controller;
  final bool isSubmitting;
  final VoidCallback onSend;

  const RequirementCommentsSection({
    super.key,
    required this.comments,
    required this.controller,
    required this.isSubmitting,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Iconsax.message_text, size: 20, color: AppColor.primary),
            const SizedBox(width: 8),
            Text('Comments & Discussion', style: AppTypography.titleSmall.bold),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '${comments.length}',
                style: AppTypography.caption.semiBold.withColor(AppColor.primary),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (comments.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColor.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColor.borderLight),
            ),
            child: Text(
              'No comments yet. Start the conversation!',
              style: AppTypography.bodySmall.withColor(AppColor.textSecondary),
              textAlign: TextAlign.center,
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: comments.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _buildCommentTile(comments[index]),
          ),
        const SizedBox(height: 16),
        _buildInputField(),
      ],
    );
  }

  Widget _buildCommentTile(CommentModel comment) {
    final formattedTime = DateFormat('MMM dd, hh:mm a').format(comment.timestamp);
    final cityLabel = comment.resolvedCityLabel;
    final designation = comment.resolvedDesignation;
    final business = comment.resolvedCompanyName;
    final category = comment.resolvedCategory;
    final impactScore = comment.resolvedImpactScore;
    final isVerified = comment.resolvedIsVerified;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          UserStatusAvatar(
            userId: comment.userId,
            avatarUrl: comment.userAvatar,
            userName: comment.userName,
            size: 40,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        (comment.userName.isNotEmpty ? comment.userName : 'Peer').toUpperCase(),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF0F172A),
                        ),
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
                      Icon(Icons.person, size: 13, color: AppColor.primary),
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
                    const SizedBox(width: 6),
                    Text(formattedTime, style: AppTypography.caption.withColor(AppColor.textTertiary)),
                  ],
                ),

                // City & Designation Side-by-Side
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

                // Business & Category Side-by-Side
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
                Text(comment.content, style: AppTypography.bodySmall.withColor(AppColor.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputField() {
    return Container(
      decoration: BoxDecoration(
        color: AppColor.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: AppTypography.bodySmall,
              decoration: const InputDecoration(
                hintText: 'Add a comment or response...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              ),
            ),
          ),
          IconButton(
            onPressed: isSubmitting ? null : onSend,
            icon: isSubmitting
                ? SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: AppColor.primary),
                  )
                : Icon(Iconsax.send_1, color: AppColor.primary, size: 20),
          ),
        ],
      ),
    );
  }
}
