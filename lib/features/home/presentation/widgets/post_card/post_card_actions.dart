import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_likes_bottom_sheet.dart';

class PostCardActions extends StatelessWidget {
  final PostModel post;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onShare;
  final VoidCallback? onLikesTap;

  const PostCardActions({
    super.key,
    required this.post,
    required this.onLike,
    required this.onComment,
    required this.onShare,
    this.onLikesTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 16, 12),
      child: Row(
        children: [
          _buildLikeButton(context),
          const SizedBox(width: 16),
          _buildCommentButton(),
          const Spacer(),
          _buildShareButton(),
        ],
      ),
    );
  }

  Widget _buildLikeButton(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        InkWell(
          onTap: onLike,
          borderRadius: BorderRadius.circular(20),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Icon(
              post.isLiked ? Iconsax.heart5 : Iconsax.heart,
              color: post.isLiked ? Colors.red : Colors.black,
              size: 24,
            ),
          ),
        ),
        const SizedBox(width: 3),
        InkWell(
          onTap: () {
            if (onLikesTap != null) {
              onLikesTap!();
            } else {
              showPostLikesBottomSheet(context, postId: post.id);
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Text(
              '${post.likes}',
              style: AppTypography.labelMedium.copyWith(
                color: Colors.black,
                fontWeight: FontWeight.w600,
                fontSize: 16,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCommentButton() {
    return InkWell(
      onTap: onComment,
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          const Icon(Iconsax.message, color: Colors.black, size: 24),
          const SizedBox(width: 4),
          Text(
            post.comments > 0 ? '${post.comments}' : 'Add Comment',
            style: AppTypography.labelMedium.copyWith(
              color: Colors.black,
              fontWeight: FontWeight.w600,
              fontSize: post.comments > 0 ? 16 : 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShareButton() {
    return InkWell(
      onTap: onShare,
      borderRadius: BorderRadius.circular(20),
      child: Row(
        children: [
          Icon(Icons.share_outlined, color: Colors.black, size: 24),
          // const SizedBox(width: 3),
          // Text(
          //   '${post.comments}',
          //   style: AppTypography.labelMedium.copyWith(
          //     color: Colors.black,
          //     fontWeight: FontWeight.w600,
          //     fontSize: 16,
          //   ),
          // ),
        ],
      ),
    );
  }
}
