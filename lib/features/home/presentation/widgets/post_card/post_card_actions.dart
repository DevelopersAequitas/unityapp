import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

class PostCardActions extends StatelessWidget {
  final PostModel post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;

  const PostCardActions({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
      child: Row(
        children: [
          _buildLikeButton(),
          const SizedBox(width: 20),
          _buildCommentButton(),
          const Spacer(),
          _buildShareButton(),
        ],
      ),
    );
  }

  Widget _buildLikeButton() {
    return InkWell(
      onTap: onLike,
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Icon(
            post.isLiked ? Iconsax.heart5 : Iconsax.heart,
            color: post.isLiked ? Colors.red : Colors.grey.shade400,
            size: 22,
          ),
          const SizedBox(width: 6),
          Text(
            '${post.likes}',
            style: AppTypography.labelMedium.copyWith(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentButton() {
    return InkWell(
      onTap: onComment,
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Icon(Iconsax.message, color: Colors.amber.shade400, size: 20),
          const SizedBox(width: 6),
          Text(
            '${post.comments}',
            style: AppTypography.labelMedium.copyWith(
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton() {
    return PrimaryPillButton(
      hasElevation: false,
      label: 'Share Post',
      onPressed: onShare,
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      textStyle: TextStyle(
        fontSize: 13,
        color: AppColor.background,
        fontFamily: 'Libre_Franklin',
        fontWeight: FontWeight.w500,
      ),
    );
  }
}
