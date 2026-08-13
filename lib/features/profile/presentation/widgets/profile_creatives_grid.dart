import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/shimmer_widget.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import 'package:unity/utils/media_url_utils.dart';

class ProfileCreativesGrid extends StatelessWidget {
  final List<dynamic> creatives;
  final bool isLoading;
  final double Function(double) scaleFor;

  const ProfileCreativesGrid({
    super.key,
    required this.creatives,
    required this.isLoading,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return _buildShimmerGrid();
    }

    if (creatives.isEmpty) {
      return _buildEmptyState();
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: creatives.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: scaleFor(4),
        mainAxisSpacing: scaleFor(4),
        childAspectRatio: 1080 / 1350, // standard portrait ratio for creatives
      ),
      itemBuilder: (context, index) {
        final creative = creatives[index];
        return GestureDetector(
          onTap: () => _showCreativeDetail(context, creative),
          child: _buildCreativeItem(context, creative),
        );
      },
    );
  }

  Widget _buildCreativeItem(BuildContext context, dynamic creative) {
    // Attempt to extract image url from standard payload fields
    String? imageUrl;
    if (creative is Map) {
      imageUrl =
          creative['creative_url']?.toString() ??
          creative['creative_image']?.toString() ??
          creative['creative_image_url']?.toString() ??
          creative['image_url']?.toString() ??
          creative['image']?.toString();

      // Sometimes it is nested in meta or attributes
      if (imageUrl == null || imageUrl.isEmpty) {
        final meta = creative['meta'];
        if (meta is Map) {
          imageUrl =
              meta['creative_image']?.toString() ??
              meta['image_url']?.toString();
        }
      }

      if (imageUrl != null && imageUrl.isNotEmpty) {
        imageUrl = MediaUrlUtils.resolveMediaUrl(imageUrl);
      }
    }

    final String title =
        (creative is Map ? creative['title']?.toString() : null) ?? 'Creative';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(scaleFor(12)),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.2),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (imageUrl != null && imageUrl.isNotEmpty)
            CachedNetworkImage(
              imageUrl: imageUrl,
              fit: BoxFit.cover,
              errorWidget: (context, url, error) =>
                  _buildTextFallback(title),
              placeholder: (context, url) => const ShimmerContainer(
                width: double.infinity,
                height: double.infinity,
              ),
            )
          else
            _buildTextFallback(title),

          // Hover overlay gradient
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            height: scaleFor(40),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Colors.black54, Colors.transparent],
                ),
              ),
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(6),
                vertical: scaleFor(4),
              ),
              alignment: Alignment.bottomLeft,
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: scaleFor(10),
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTextFallback(String title) {
    return Container(
      color: AppColor.primary.withValues(alpha: 0.1),
      padding: EdgeInsets.all(scaleFor(8)),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.brush_outlined,
            size: scaleFor(24),
            color: AppColor.primary.withValues(alpha: 0.7),
          ),
          SizedBox(height: scaleFor(4)),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: scaleFor(10),
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w500,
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
            size: scaleFor(64),
            color: AppColor.textSecondary.withValues(alpha: 0.5),
          ),
          SizedBox(height: scaleFor(16)),
          Text(
            'No Creatives Yet',
            style: TextStyle(
              color: AppColor.textSecondary,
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
      itemCount: 6,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: scaleFor(4),
        mainAxisSpacing: scaleFor(4),
        childAspectRatio: 1080 / 1350,
      ),
      itemBuilder: (context, index) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(scaleFor(12)),
        ),
        clipBehavior: Clip.antiAlias,
        child: const ShimmerContainer(
          width: double.infinity,
          height: double.infinity,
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
      imageUrl =
          creative['creative_url']?.toString() ??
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
          imageUrl ??=
              meta['creative_image']?.toString() ??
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

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => FullScreenImageViewer(
            imageUrl: imageUrl!,
            showShareAndSave: true,
            title: cleanTitle.isNotEmpty ? cleanTitle : null,
            customShareText: shareMsg,
            shareUrl: 'https://${AppEnvironment.appDomain}',
            heroTag:
                'creative_${creative is Map ? (creative['id']?.toString() ?? imageUrl) : imageUrl}',
          ),
        ),
      );
    }
  }
}
