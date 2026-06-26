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
    final filteredPosts = posts.where((post) {
      final hasImage = post.imageUrl != null && post.imageUrl!.isNotEmpty;
      final hasVideo = post.videoUrl != null && post.videoUrl!.isNotEmpty;
      return hasImage || hasVideo;
    }).toList();

    if (isLoading) {
      return _buildShimmerGrid();
    }

    if (filteredPosts.isEmpty) {
      return _buildEmptyState();
    }

    return SizedBox(
      height: scaleFor(120),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: filteredPosts.length,
        itemBuilder: (context, index) {
          final post = filteredPosts[index];
          return GestureDetector(
            onTap: () => onPostTap(post),
            child: Container(
              width: scaleFor(120),
              margin: EdgeInsets.only(right: scaleFor(8)),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(scaleFor(12)),
                border: Border.all(color: AppColor.borderLight),
              ),
              child: _buildPostItem(post),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPostItem(PostModel post) {
    final bool isVideo = post.type == PostType.video;
    final url = post.imageUrl;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        border: Border.all(color: Colors.grey.shade200, width: 0.5),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (url != null && url.isNotEmpty)
            Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _buildTextFallback(post.content),
            )
          else
            _buildTextFallback(post.content),
          if (isVideo)
            Positioned(
              top: scaleFor(8),
              right: scaleFor(8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                  size: 16,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTextFallback(String content) {
    return Container(
      padding: EdgeInsets.all(scaleFor(8)),
      alignment: Alignment.center,
      child: Text(
        content,
        maxLines: 4,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: scaleFor(10),
          color: AppColor.textSecondary,
          fontWeight: FontWeight.w400,
        ),
      ),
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
    return SizedBox(
      height: scaleFor(120),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: 4,
        itemBuilder: (context, index) => Padding(
          padding: EdgeInsets.only(right: scaleFor(8)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(scaleFor(12)),
            child: ShimmerContainer(width: scaleFor(120), height: scaleFor(120)),
          ),
        ),
      ),
    );
  }
}
