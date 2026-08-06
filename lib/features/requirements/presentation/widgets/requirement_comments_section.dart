import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:intl/intl.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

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
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (context, index) => _buildCommentTile(comments[index]),
          ),
        const SizedBox(height: 16),
        _buildInputField(),
      ],
    );
  }

  Widget _buildCommentTile(CommentModel comment) {
    final formattedTime = DateFormat('MMM dd, hh:mm a').format(comment.timestamp);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColor.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 14,
                backgroundColor: AppColor.primary.withValues(alpha: 0.1),
                backgroundImage: comment.userAvatar.isNotEmpty
                    ? NetworkImage(comment.userAvatar)
                    : null,
                child: comment.userAvatar.isEmpty
                    ? Text(
                        comment.userName.isNotEmpty ? comment.userName[0].toUpperCase() : 'U',
                        style: AppTypography.caption.bold.withColor(AppColor.primary),
                      )
                    : null,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  comment.userName.isNotEmpty ? comment.userName : 'Member',
                  style: AppTypography.bodySmall.semiBold,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Text(formattedTime, style: AppTypography.caption.withColor(AppColor.textTertiary)),
            ],
          ),
          const SizedBox(height: 6),
          Text(comment.content, style: AppTypography.bodySmall.withColor(AppColor.textPrimary)),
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
