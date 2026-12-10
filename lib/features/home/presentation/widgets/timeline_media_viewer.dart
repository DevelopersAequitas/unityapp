import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';
import '../../../../core/screens/media_preview_screen.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/utils/media_url_utils.dart';
import '../../domain/entities/timeline_media_entity.dart';

/// In-feed media widget that auto-sizes to each image/video's natural dimensions
/// and plays muted inline video when >= 60% visible in the viewport.
class TimelineMediaViewer extends StatefulWidget {
  final TimelineMediaEntity media;
  final bool autoPlay;
  final bool fillParent;
  final VoidCallback? onDoubleTap;

  const TimelineMediaViewer({
    super.key,
    required this.media,
    this.autoPlay = true,
    this.fillParent = false,
    this.onDoubleTap,
  });

  @override
  State<TimelineMediaViewer> createState() => _TimelineMediaViewerState();
}

class _TimelineMediaViewerState extends State<TimelineMediaViewer> {
  VideoPlayerController? _controller;
  bool _isInitializing = false;
  bool _videoReady = false;
  bool _videoError = false;
  bool _isMuted = true;
  double _visibleFraction = 0.0;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(covariant TimelineMediaViewer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoPlay != widget.autoPlay) {
      if (!widget.autoPlay) {
        _controller?.pause();
      } else if (_visibleFraction >= 0.6) {
        _handleVisibilityChange(_visibleFraction);
      }
    }
  }

  double? _knownAspectRatio() {
    final w = widget.media.width;
    final h = widget.media.height;
    if (w != null && h != null && w > 0 && h > 0) {
      return (w / h).clamp(0.55, 2.4).toDouble();
    }
    return null;
  }

  void _handleVisibilityChange(double fraction) {
    _visibleFraction = fraction;
    if (!mounted || !widget.media.isVideo) return;

    if (fraction >= 0.6) {
      if (_controller == null && !_isInitializing && !_videoError) {
        _initVideo();
      } else if (_controller != null &&
          _videoReady &&
          widget.autoPlay &&
          !_controller!.value.isPlaying) {
        _controller!.play();
      }
    } else if (fraction < 0.4) {
      if (_controller != null && _controller!.value.isPlaying) {
        _controller!.pause();
      }
    }
  }

  Future<void> _initVideo() async {
    if (_isInitializing || _controller != null || widget.media.url.isEmpty) {
      return;
    }
    _isInitializing = true;
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.media.url),
        httpHeaders: MediaUrlUtils.authHeaders ?? const {},
      );
      _controller = controller;
      await controller.initialize();
      if (!mounted) {
        controller.dispose();
        return;
      }
      controller.setLooping(true);
      controller.setVolume(_isMuted ? 0 : 1);

      if (_visibleFraction >= 0.6 && widget.autoPlay) {
        controller.play();
      }
      if (mounted) {
        setState(() {
          _videoReady = true;
          _isInitializing = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _videoError = true;
          _isInitializing = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _controller?.pause();
    _controller?.dispose();
    _controller = null;
    super.dispose();
  }

  void _openPreview() {
    if (widget.media.url.isEmpty) return;
    _controller?.pause();
    MediaPreviewScreen.show(
      context,
      media: widget.media,
      heroTag: 'timeline_media_${widget.media.url}',
    ).then((_) {
      if (widget.media.isVideo && widget.autoPlay && _visibleFraction >= 0.6) {
        _controller?.play();
      }
    });
  }

  void _toggleVideoMute() {
    final controller = _controller;
    if (controller == null || !_videoReady) return;

    final isMuted = !_isMuted;
    setState(() => _isMuted = isMuted);
    controller.setVolume(isMuted ? 0 : 1);
  }

  @override
  Widget build(BuildContext context) {
    final Widget body;
    if (widget.media.isVideo) {
      final double videoAspectRatio;
      if (_videoReady &&
          _controller != null &&
          _controller!.value.aspectRatio > 0) {
        videoAspectRatio =
            _controller!.value.aspectRatio.clamp(0.55, 2.2).toDouble();
      } else {
        videoAspectRatio = _knownAspectRatio() ?? (16 / 9);
      }
      body = widget.fillParent
          ? _buildVideo()
          : AspectRatio(aspectRatio: videoAspectRatio, child: _buildVideo());
    } else {
      body = _buildImage(context);
    }

    final mediaContent = GestureDetector(
      onTap: _openPreview,
      onDoubleTap: widget.onDoubleTap,
      child: SizedBox(
        width: double.infinity,
        child: ClipRect(clipBehavior: Clip.hardEdge, child: body),
      ),
    );

    if (widget.media.isVideo) {
      return VisibilityDetector(
        key: Key('timeline_video_${widget.media.url}'),
        onVisibilityChanged: (info) =>
            _handleVisibilityChange(info.visibleFraction),
        child: mediaContent,
      );
    }

    return mediaContent;
  }

  Widget _buildImage(BuildContext context) {
    if (widget.media.url.isEmpty) {
      return SizedBox(height: 200, child: _errorBox(context));
    }

    if (widget.fillParent) {
      return SizedBox.expand(
        child: Hero(
          tag: 'timeline_media_${widget.media.url}',
          child: CachedNetworkImage(
            imageUrl: widget.media.url,
            httpHeaders: MediaUrlUtils.authHeaders,
            fit: BoxFit.contain,
            alignment: Alignment.center,
            memCacheWidth: 1080,
            placeholder: (_, _) => _loadingBox(context),
            errorWidget: (_, _, _) => _errorBox(context),
          ),
        ),
      );
    }

    final knownRatio = _knownAspectRatio();
    if (knownRatio != null) {
      return AspectRatio(
        aspectRatio: knownRatio,
        child: Hero(
          tag: 'timeline_media_${widget.media.url}',
          child: CachedNetworkImage(
            imageUrl: widget.media.url,
            httpHeaders: MediaUrlUtils.authHeaders,
            width: double.infinity,
            fit: BoxFit.cover,
            alignment: Alignment.center,
            memCacheWidth: 1080,
            placeholder: (_, _) => _loadingBox(context),
            errorWidget: (_, _, _) => _errorBox(context),
          ),
        ),
      );
    }

    // No pre-supplied dimensions: size naturally to full width & intrinsic aspect ratio.
    return ConstrainedBox(
      constraints: const BoxConstraints(maxHeight: 560),
      child: Hero(
        tag: 'timeline_media_${widget.media.url}',
        child: CachedNetworkImage(
          imageUrl: widget.media.url,
          httpHeaders: MediaUrlUtils.authHeaders,
          width: double.infinity,
          fit: BoxFit.fitWidth,
          alignment: Alignment.center,
          memCacheWidth: 1080,
          placeholder: (_, _) => SizedBox(
            height: 220,
            width: double.infinity,
            child: _loadingBox(context),
          ),
          errorWidget: (_, _, _) => SizedBox(
            height: 120,
            width: double.infinity,
            child: _errorBox(context),
          ),
        ),
      ),
    );
  }

  Widget _buildVideo() {
    if (!_videoReady || _controller == null || _videoError) {
      return _buildVideoPlaceholder();
    }

    final videoSize = _controller!.value.size;
    final hasValidSize = videoSize.width > 0 && videoSize.height > 0;

    return ClipRect(
      clipBehavior: Clip.hardEdge,
      child: Container(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          alignment: Alignment.center,
          children: [
            Center(
              child: hasValidSize
                  ? FittedBox(
                      fit: BoxFit.contain,
                      clipBehavior: Clip.hardEdge,
                      child: SizedBox(
                        width: videoSize.width,
                        height: videoSize.height,
                        child: VideoPlayer(_controller!),
                      ),
                    )
                  : AspectRatio(
                      aspectRatio: _controller!.value.aspectRatio > 0
                          ? _controller!.value.aspectRatio
                          : 16 / 9,
                      child: VideoPlayer(_controller!),
                    ),
            ),
            Positioned(
              bottom: 10,
              right: 10,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: _toggleVideoMute,
                child: Semantics(
                  button: true,
                  label: _isMuted ? 'Unmute video' : 'Mute video',
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.6),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Icon(
                      _isMuted
                          ? Icons.volume_off_rounded
                          : Icons.volume_up_rounded,
                      size: 18,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.play_circle_outline_rounded,
                      size: 14,
                      color: Colors.white,
                    ),
                    SizedBox(width: 4),
                    Text(
                      'Tap to watch',
                      style: TextStyle(color: Colors.white, fontSize: 11),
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

  Widget _buildVideoPlaceholder() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E293B)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: AppColor.brandGradient,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Center(
                child: Icon(
                  Icons.play_arrow_rounded,
                  color: Colors.white,
                  size: 34,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.15),
                  width: 0.8,
                ),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.videocam_outlined, size: 14, color: Colors.white),
                  SizedBox(width: 5),
                  Text(
                    'Watch Video',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _loadingBox(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceSubtle,
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: AppColor.primaryBlue,
          ),
        ),
      ),
    );
  }

  Widget _errorBox(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      color: isDark ? AppColor.darkSurfaceSubtle : AppColor.lightSurfaceSubtle,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.hide_image_outlined,
              size: 28,
              color: AppColor.lightTextDisabled,
            ),
            SizedBox(height: 6),
            Text(
              'Image unavailable',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppColor.lightTextTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
