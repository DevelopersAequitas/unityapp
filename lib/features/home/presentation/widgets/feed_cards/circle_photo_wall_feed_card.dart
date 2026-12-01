import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';

/// Wave 2 - Widget 07: Circle Photo Wall (`L4 Photo Wall`)
/// Displays a collage of meeting & networking moments from the user's circle or chapter.
class CirclePhotoWallFeedCard extends StatelessWidget {
  final String? circleId;
  final String circleName;
  final String meetingTitle;
  final String meetingMeta;
  final String caption;
  final List<String> photoUrls;
  final int totalPhotos;
  final VoidCallback? onViewAlbum;

  const CirclePhotoWallFeedCard({
    super.key,
    this.circleId,
    required this.circleName,
    this.meetingTitle = 'Chapter Networking Meet',
    this.meetingMeta = 'Recent Chapter Activity',
    this.caption = 'Key takeaways and peer networking moments from our chapter.',
    required this.photoUrls,
    this.totalPhotos = 0,
    this.onViewAlbum,
  });

  void _shareWall() {
    final text = 'Moments from $circleName: "$meetingTitle"\n'
        'Check out the weekly chapter networking album on PeersGlobal Unity!';
    SharePlus.instance.share(ShareParams(text: text));
  }

  void _openCircle(BuildContext context) {
    if (onViewAlbum != null) {
      onViewAlbum!();
      return;
    }
    if (circleId != null && circleId!.isNotEmpty) {
      Navigator.pushNamed(context, AppRoutes.circleDetails, arguments: {
        'circleId': circleId,
        'circleName': circleName,
      });
    }
  }

  Widget _buildImageTile(String? rawUrl, {bool showMoreOverlay = false, int moreCount = 0}) {
    final resolvedUrl = rawUrl != null ? MediaUrlUtils.resolve(rawUrl) : null;

    return Container(
      decoration: BoxDecoration(
        color: TimelineCardTheme.feedMist,
        borderRadius: BorderRadius.circular(10),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (resolvedUrl != null)
            CachedNetworkImage(
              imageUrl: resolvedUrl,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) => Container(
                color: TimelineCardTheme.feedMist,
                child: const Icon(Icons.broken_image_rounded, color: TimelineCardTheme.textSecondary),
              ),
              placeholder: (context, url) => Container(color: TimelineCardTheme.feedMist),
            )
          else
            Container(
              color: TimelineCardTheme.feedMist,
              child: const Icon(Icons.image_rounded, color: TimelineCardTheme.textSecondary),
            ),
          if (showMoreOverlay)
            Container(
              color: Colors.black.withOpacity(0.55),
              alignment: Alignment.center,
              child: Text(
                '+$moreCount',
                style: const TextStyle(
                  fontFamily: 'Inter',
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (photoUrls.isEmpty) return const SizedBox.shrink();

    final heroPhoto = photoUrls.isNotEmpty ? photoUrls[0] : null;
    final thumb1 = photoUrls.length > 1 ? photoUrls[1] : null;
    final thumb2 = photoUrls.length > 2 ? photoUrls[2] : null;
    final thumb3 = photoUrls.length > 3 ? photoUrls[3] : null;
    final thumb4 = photoUrls.length > 4 ? photoUrls[4] : null;
    final remainingCount = totalPhotos > 5 ? (totalPhotos - 4) : 0;

    return Container(
      margin: TimelineCardTheme.cardMargin,
      decoration: TimelineCardTheme.standardCardDecoration,
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: TimelineCardTheme.actionBlue.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.photo_library_rounded,
                    size: 18,
                    color: TimelineCardTheme.actionBlue,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'CIRCLE MOMENTS',
                        style: TextStyle(
                          fontFamily: 'Inter',
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                          color: TimelineCardTheme.actionBlue,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        circleName,
                        style: TimelineCardTheme.titleMedium.copyWith(fontSize: 15),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        meetingMeta,
                        style: TimelineCardTheme.captionStyle.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: _shareWall,
                  icon: const Icon(Icons.share_outlined, size: 20, color: TimelineCardTheme.textSecondary),
                  tooltip: 'Share Album',
                ),
              ],
            ),
          ),

          // 5-Photo Collage Grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              height: 210,
              child: Row(
                children: [
                  // Left: Hero photo
                  Expanded(
                    flex: 6,
                    child: _buildImageTile(heroPhoto),
                  ),
                  const SizedBox(width: 6),
                  // Right: 2x2 grid of thumbnails
                  Expanded(
                    flex: 4,
                    child: Column(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(child: _buildImageTile(thumb1)),
                              const SizedBox(width: 6),
                              Expanded(child: _buildImageTile(thumb2)),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: Row(
                            children: [
                              Expanded(child: _buildImageTile(thumb3)),
                              const SizedBox(width: 6),
                              Expanded(
                                child: _buildImageTile(
                                  thumb4,
                                  showMoreOverlay: remainingCount > 0,
                                  moreCount: remainingCount,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Caption
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              caption,
              style: TimelineCardTheme.bodyRegular.copyWith(
                fontSize: 13,
                color: TimelineCardTheme.textPrimary.withOpacity(0.85),
                height: 1.4,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(height: 14),

          // Primary CTA Button
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              height: TimelineCardTheme.buttonHeight,
              child: ElevatedButton.icon(
                onPressed: () => _openCircle(context),
                icon: const Icon(Icons.collections_rounded, size: 18, color: Colors.white),
                label: Text(
                  'View Circle Album ($totalPhotos Photos)',
                  style: TimelineCardTheme.buttonText,
                ),
                style: TimelineCardTheme.primaryButtonStyle.copyWith(
                  backgroundColor: WidgetStateProperty.all(TimelineCardTheme.actionBlue),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
