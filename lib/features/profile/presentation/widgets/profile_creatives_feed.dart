import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:intl/intl.dart';
import 'package:unity/utils/media_url_utils.dart';

/// Displays creatives in a vertical timeline/feed layout
/// (big cards, one per row — matching the post feed style).
class ProfileCreativesFeed extends StatelessWidget {
  final List<dynamic> creatives;
  final bool isLoading;
  final double Function(double) scaleFor;

  const ProfileCreativesFeed({
    super.key,
    required this.creatives,
    required this.isLoading,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerFeed();
    }

    if (creatives.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: creatives.length,
      separatorBuilder: (context, i) => SizedBox(height: scaleFor(14)),
      itemBuilder: (context, index) {
        final creative = creatives[index];
        return GestureDetector(
          onTap: () => _showCreativeDetail(context, creative),
          child: _buildCreativeCard(context, creative),
        );
      },
    );
  }

  Widget _buildCreativeCard(BuildContext context, dynamic creative) {
    String? imageUrl;
    String title = 'Creative';
    String? description;
    String? dateStr;
    int? likesCount;
    int? commentsCount;

    if (creative is Map) {
      imageUrl = creative['creative_url']?.toString() ??
          creative['creative_image']?.toString() ??
          creative['creative_image_url']?.toString() ??
          creative['image_url']?.toString() ??
          creative['image']?.toString();

      if (imageUrl == null || imageUrl.isEmpty) {
        final meta = creative['meta'];
        if (meta is Map) {
          imageUrl = meta['creative_image']?.toString() ??
              meta['image_url']?.toString();
        }
      }

      if (imageUrl != null && imageUrl.isNotEmpty) {
        imageUrl = MediaUrlUtils.resolveMediaUrl(imageUrl);
      }

      title = creative['title']?.toString() ?? 'Creative';
      description = creative['description']?.toString() ??
          creative['caption']?.toString();
      dateStr = creative['created_at']?.toString() ??
          creative['date']?.toString() ??
          creative['posted_at']?.toString();
      final rawLikes = creative['likes_count'];
      likesCount = rawLikes is int ? rawLikes : null;
      final rawComments = creative['comments_count'];
      commentsCount = rawComments is int ? rawComments : null;
    }

    // Format date
    String formattedDate = '';
    if (dateStr != null && dateStr.isNotEmpty) {
      try {
        final dt = DateTime.parse(dateStr);
        formattedDate = DateFormat('MMM dd, yyyy').format(dt);
      } catch (_) {
        formattedDate = dateStr;
      }
    }

    final heroTag =
        'creative_${creative is Map ? (creative['id']?.toString() ?? imageUrl ?? 'c$hashCode') : 'c$hashCode'}';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(scaleFor(16)),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Image ──────────────────────────────────────────────────
          if (imageUrl != null && imageUrl.isNotEmpty)
            Hero(
              tag: heroTag,
              child: CachedNetworkImage(
                imageUrl: imageUrl,
                width: double.infinity,
                fit: BoxFit.cover,
                placeholder: (ctx, url) => ShimmerContainer(
                  width: double.infinity,
                  height: scaleFor(240),
                ),
                errorWidget: (ctx, url, error) => _buildImageFallback(title),
              ),
            )
          else
            _buildImageFallback(title),

          // ── Content ────────────────────────────────────────────────
          Padding(
            padding: EdgeInsets.all(scaleFor(14)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Title
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    fontSize: scaleFor(15),
                    color: AppColor.textHeading,
                  ),
                ),

                // Description
                if (description != null && description.isNotEmpty) ...[
                  SizedBox(height: scaleFor(6)),
                  Text(
                    description,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                      fontSize: scaleFor(13),
                      height: 1.5,
                    ),
                  ),
                ],

                SizedBox(height: scaleFor(10)),

                // ── Footer row ──────────────────────────────────────
                Row(
                  children: [
                    // Date
                    if (formattedDate.isNotEmpty) ...[
                      Icon(
                        Icons.calendar_today_outlined,
                        size: scaleFor(12),
                        color: AppColor.textTertiary,
                      ),
                      SizedBox(width: scaleFor(4)),
                      Text(
                        formattedDate,
                        style: TextStyle(
                          color: AppColor.textTertiary,
                          fontSize: scaleFor(12),
                        ),
                      ),
                    ],
                    const Spacer(),
                    // Likes
                    if (likesCount != null) ...[
                      Icon(
                        Icons.favorite_border_rounded,
                        size: scaleFor(14),
                        color: AppColor.textSecondary,
                      ),
                      SizedBox(width: scaleFor(4)),
                      Text(
                        '$likesCount',
                        style: TextStyle(
                          color: AppColor.textSecondary,
                          fontSize: scaleFor(12),
                        ),
                      ),
                      SizedBox(width: scaleFor(12)),
                    ],
                    // Comments
                    if (commentsCount != null) ...[
                      Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: scaleFor(14),
                        color: AppColor.textSecondary,
                      ),
                      SizedBox(width: scaleFor(4)),
                      Text(
                        '$commentsCount',
                        style: TextStyle(
                          color: AppColor.textSecondary,
                          fontSize: scaleFor(12),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageFallback(String title) {
    return Container(
      height: scaleFor(200),
      color: AppColor.primary.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.brush_outlined,
            size: scaleFor(40),
            color: AppColor.primary.withValues(alpha: 0.5),
          ),
          SizedBox(height: scaleFor(8)),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
            child: Text(
              title,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColor.textSecondary,
                fontSize: scaleFor(13),
              ),
            ),
          ),
        ],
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
            Icons.palette_outlined,
            size: scaleFor(56),
            color: AppColor.textTertiary.withValues(alpha: 0.4),
          ),
          SizedBox(height: scaleFor(14)),
          Text(
            'No Creatives Yet',
            style: TextStyle(
              color: AppColor.textTertiary,
              fontSize: scaleFor(15),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerFeed() {
    return Column(
      children: List.generate(
        2,
        (index) => Padding(
          padding: EdgeInsets.only(bottom: scaleFor(14)),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(scaleFor(16)),
              color: Colors.white,
              border: Border.all(color: AppColor.borderLight),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerContainer(
                  width: double.infinity,
                  height: scaleFor(220),
                ),
                Padding(
                  padding: EdgeInsets.all(scaleFor(14)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ShimmerContainer(
                          width: double.infinity, height: scaleFor(16)),
                      SizedBox(height: scaleFor(8)),
                      ShimmerContainer(
                          width: scaleFor(200), height: scaleFor(12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showCreativeDetail(BuildContext context, dynamic creative) {
    String? imageUrl;
    String? title;
    if (creative is Map) {
      title = creative['title']?.toString() ??
          creative['name']?.toString() ??
          creative['creative_title']?.toString() ??
          creative['creative_name']?.toString() ??
          creative['badge_title']?.toString() ??
          creative['badge_name']?.toString() ??
          creative['type']?.toString();
      imageUrl = creative['creative_url']?.toString() ??
          creative['creative_image']?.toString() ??
          creative['creative_image_url']?.toString() ??
          creative['image_url']?.toString() ??
          creative['image']?.toString();
      if (imageUrl == null || imageUrl.isEmpty || title == null || title.isEmpty) {
        final meta = creative['meta'];
        if (meta is Map) {
          title ??= meta['title']?.toString() ??
              meta['name']?.toString() ??
              meta['badge_title']?.toString() ??
              meta['badge_name']?.toString() ??
              meta['creative_title']?.toString() ??
              meta['creative_name']?.toString();
          imageUrl ??= meta['creative_image']?.toString() ??
              meta['image_url']?.toString();
        }
      }
    }

    if (imageUrl != null && imageUrl.isNotEmpty) {
      final String cleanTitle = (title != null && title.trim().isNotEmpty) ? title.trim() : 'Recognition';
      final String shareMsg = 'Honored to share my "$cleanTitle" Recognition Badge on ${AppEnvironment.appName}! 🌟\n\n'
          '"Peers are Partners in Business and Friends in Life."\n\n'
          'Connect with us: https://${AppEnvironment.appDomain}\n\n'
          '#PeersGlobal #UnityApp #CommunityOfCollaboration #PeerCollaboration';

      final heroTag =
          'creative_${creative is Map ? (creative['id']?.toString() ?? imageUrl) : imageUrl}';
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FullScreenImageViewer(
            imageUrl: imageUrl!,
            showShareAndSave: true,
            title: cleanTitle.isNotEmpty ? cleanTitle : null,
            customShareText: shareMsg,
            shareUrl: 'https://${AppEnvironment.appDomain}',
            heroTag: heroTag,
          ),
        ),
      );
    }
  }
}
