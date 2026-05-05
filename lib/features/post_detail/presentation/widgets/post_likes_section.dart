import 'package:flutter/material.dart';
import 'package:unity/theme/typography/app_typography.dart';

class PostLikesSection extends StatelessWidget {
  final int likesCount;

  const PostLikesSection({
    super.key,
    required this.likesCount,
  });

  @override
  Widget build(BuildContext context) {
    if (likesCount == 0) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
      child: Row(
        children: [
          const Icon(Icons.favorite, color: Colors.red, size: 18),
          const SizedBox(width: 8),
          Text(
            '$likesCount ${likesCount == 1 ? 'like' : 'likes'}',
            style: AppTypography.listTitle.semiBold.withColor(Colors.black),
          ),
        ],
      ),
    );
  }
}
