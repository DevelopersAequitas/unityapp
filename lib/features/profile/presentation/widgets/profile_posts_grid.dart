import 'package:flutter/material.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/shimmer_widget.dart';

class ProfilePostsGrid extends StatelessWidget {
  final List<PostModel> posts;
  final bool isLoading;
  final double Function(double) scaleFor;
  final Function(PostModel) onPostTap;

  const ProfilePostsGrid({
    super.key,
    required this.posts,
    required this.isLoading,
    required this.scaleFor,
    required this.onPostTap,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerGrid();
    }

    if (posts.isEmpty) {
      return _buildEmptyState();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: posts.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
      ),
      itemBuilder: (context, index) {
        final post = posts[index];
        return GestureDetector(
          onTap: () => onPostTap(post),
          child: _buildPostItem(post),
        );
      },
    );
  }

  Widget _buildPostItem(PostModel post) {
    final bool isVideo = post.type == PostType.video;
    final url = isVideo ? post.imageUrl : post.imageUrl;

    return Stack(
      fit: StackFit.expand,
      children: [
        if (url != null)
          Image.network(
            url,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) =>
                Container(color: Colors.grey.shade200),
          )
        else
          Container(color: Colors.grey.shade200),
        if (isVideo)
          const Positioned(
            top: 8,
            right: 8,
            child: Icon(
              Icons.play_circle_outline,
              color: Colors.white,
              size: 20,
            ),
          ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Container(
      height: scaleFor(200),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.grid_off_outlined,
            size: scaleFor(64),
            color: AppColor.textTertiary.withValues(alpha: 0.5),
          ),
          SizedBox(height: scaleFor(16)),
          Text(
            'No Posts Yet',
            style: TextStyle(
              color: AppColor.textTertiary,
              fontSize: scaleFor(16),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 9,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: scaleFor(2),
        mainAxisSpacing: scaleFor(2),
      ),
      itemBuilder: (_, __) => const ShimmerContainer(width: 100, height: 100),
    );
  }
}
