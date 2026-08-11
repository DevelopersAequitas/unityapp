import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/post_detail/presentation/widgets/post_likes_bottom_sheet.dart';

class PostLikesSection extends StatelessWidget {
  final int likesCount;
  final List<LikeModel> likes;
  final bool isLoading;
  final String? postId;
  final VoidCallback? onTap;

  const PostLikesSection({
    super.key,
    required this.likesCount,
    this.likes = const [],
    this.isLoading = false,
    this.postId,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    if (likesCount == 0) {
      return const SizedBox.shrink();
    }

    return InkWell(
      onTap: onTap ??
          () {
            if (postId != null) {
              showPostLikesBottomSheet(
                context,
                postId: postId!,
                initialLikes: likes,
              );
            }
          },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          children: [
            const Icon(Icons.favorite, color: Colors.red, size: 18),
            const SizedBox(width: 8),
            Text(
              '$likesCount ${likesCount == 1 ? 'like' : 'likes'}',
              style: AppTypography.listTitle.semiBold.withColor(Colors.black),
            ),
            const Spacer(),
            Icon(Icons.chevron_right, color: Colors.grey.shade500, size: 20),
          ],
        ),
      ),
    );
  }
}
