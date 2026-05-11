import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:iconsax/iconsax.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/models/post_model.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'heart_animation.dart';
import 'package:unity/widgets/full_screen_media_preview.dart';

class PostCardMedia extends StatefulWidget {
  final PostModel post;
  final VoidCallback onDoubleTap;

  const PostCardMedia({
    super.key,
    required this.post,
    required this.onDoubleTap,
  });

  @override
  State<PostCardMedia> createState() => _PostCardMediaState();
}

class _PostCardMediaState extends State<PostCardMedia> {
  bool _showHeart = false;

  void _handleDoubleTap() {
    widget.onDoubleTap();
    setState(() => _showHeart = true);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    Widget mediaWidget;
    if (widget.post.type == PostType.image && widget.post.imageUrl != null) {
      mediaWidget = _buildImageMedia(widget.post.imageUrl!, screenWidth);
    } else if (widget.post.type == PostType.video &&
        widget.post.videoUrl != null) {
      mediaWidget = _buildVideoMedia();
    } else if (widget.post.type == PostType.link &&
        widget.post.linkPreview != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: _buildLinkPreview(widget.post.linkPreview!),
      );
    } else {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: GestureDetector(
          onDoubleTap: _handleDoubleTap,
          child: Stack(
            children: [
              mediaWidget,
              if (_showHeart)
                HeartAnimation(
                  onAnimationComplete: () {
                    if (mounted) setState(() => _showHeart = false);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageMedia(String imageUrl, double screenWidth) {
    final isNetworkImage =
        imageUrl.startsWith('http://') || imageUrl.startsWith('https://');
    return GestureDetector(
      onTap: () => _openMediaPreview(context, isVideo: false),
      child: AspectRatio(
        aspectRatio: widget.post.aspectRatio,
        child: isNetworkImage
            ? CachedNetworkImage(
                imageUrl: imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                errorWidget: (context, url, error) =>
                    _buildErrorPlaceholder(screenWidth),
                placeholder: (context, url) =>
                    _buildLoadingPlaceholder(screenWidth),
              )
            : Image.asset(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                errorBuilder: (context, error, stackTrace) =>
                    _buildErrorPlaceholder(screenWidth),
              ),
      ),
    );
  }

  Widget _buildVideoMedia() {
    return GestureDetector(
      onTap: () => _openMediaPreview(context, isVideo: true),
      child: AspectRatio(
        aspectRatio: widget.post.aspectRatio,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Use image thumbnail if available, else error placeholder
            widget.post.imageUrl != null
                ? CachedNetworkImage(
                    imageUrl: widget.post.imageUrl!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    errorWidget: (context, url, error) =>
                        _buildErrorPlaceholder(
                          MediaQuery.of(context).size.width,
                        ),
                    placeholder: (context, url) => _buildLoadingPlaceholder(
                      MediaQuery.of(context).size.width,
                    ),
                  )
                : _buildErrorPlaceholder(MediaQuery.of(context).size.width),

            // Premium transparent deep blur overlay
            ClipRRect(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                child: Container(
                  color: Colors.black.withValues(alpha: 0.1),
                ),
              ),
            ),

            // Play Button
            Container(
              padding: const EdgeInsets.all(12),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 10,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: const Icon(
                Icons.play_arrow_rounded,
                color: Colors.black,
                size: 40,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openMediaPreview(BuildContext context, {required bool isVideo}) {
    if (isVideo && widget.post.videoUrl == null) return;
    if (!isVideo && widget.post.imageUrl == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FullScreenMediaPreview(
          mediaUrl: isVideo ? widget.post.videoUrl! : widget.post.imageUrl!,
          isVideo: isVideo,
        ),
      ),
    );
  }

  Widget _buildLinkPreview(LinkPreview linkPreview) {
    return InkWell(
      onTap: () => _openLink(linkPreview.url),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            if (linkPreview.imageUrl != null)
              ClipRRect(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(8),
                  bottomLeft: Radius.circular(8),
                ),
                child: CachedNetworkImage(
                  imageUrl: linkPreview.imageUrl!,
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  errorWidget: (context, url, error) => Container(
                    width: 100,
                    height: 100,
                    color: Colors.grey.shade200,
                    child: const Icon(Iconsax.image, color: Colors.grey),
                  ),
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (linkPreview.siteName != null)
                      Text(
                        linkPreview.siteName!.toUpperCase(),
                        style: AppTypography.captionSmall.copyWith(
                          color: Colors.grey.shade600,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      linkPreview.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorPlaceholder(double screenWidth) {
    return AspectRatio(
      aspectRatio: widget.post.aspectRatio,
      child: Container(
        width: double.infinity,
        color: Colors.grey.shade200,
        child: const Center(child: Icon(Iconsax.image, color: Colors.grey)),
      ),
    );
  }

  Widget _buildLoadingPlaceholder(double screenWidth) {
    return AspectRatio(
      aspectRatio: widget.post.aspectRatio,
      child: Container(
        width: double.infinity,
        color: Colors.grey.shade200,
        child: const Center(child: CircularProgressIndicator()),
      ),
    );
  }

  Future<void> _openLink(String url) async {
    try {
      String urlString = url.trim();
      if (!urlString.startsWith('http://') &&
          !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }
}
