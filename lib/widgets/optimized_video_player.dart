import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:visibility_detector/visibility_detector.dart';

/// Feed video player based on `video_player`.
///
/// - Initializes only when user taps.
/// - Starts playback immediately with audio enabled.
/// - Shows loader/error + retry.
class OptimizedVideoPlayer extends StatefulWidget {
  const OptimizedVideoPlayer({
    super.key,
    required this.videoUrl,
    this.aspectRatio = 16 / 9,
    this.autoPlay = true,
    this.loop = true,
    this.startMuted = true,
  });

  final String videoUrl;
  final double aspectRatio;
  final bool autoPlay;
  final bool loop;
  final bool startMuted;

  @override
  State<OptimizedVideoPlayer> createState() => _OptimizedVideoPlayerState();
}

class _OptimizedVideoPlayerState extends State<OptimizedVideoPlayer> {
  static const Duration _initializeTimeout = Duration(seconds: 12);
  static const int _maxRetries = 3;
  static const double _playVisibilityThreshold = 0.6;

  VideoPlayerController? _controller;
  bool _isInitializing = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;
  bool _isVisible = false;
  bool _isMuted = false;

  @override
  void initState() {
    super.initState();
    _isMuted = widget.startMuted;
  }

  @override
  void didUpdateWidget(covariant OptimizedVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _disposeController();
      setState(() {
        _retryCount = 0;
        _hasError = false;
        _errorMessage = '';
        _isInitializing = false;
        _isVisible = false;
        _isMuted = widget.startMuted;
      });
    }
  }

  Future<void> _initAndMaybePlay() async {
    if (!mounted) return;
    if (_controller != null) return; // already initialized

    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(widget.videoUrl);
    if (resolvedUrl.isEmpty) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Invalid video URL';
      });
      return;
    }

    setState(() {
      _isInitializing = true;
      _hasError = false;
      _errorMessage = '';
    });

    VideoPlayerController? controller;
    try {
      final isNetwork = resolvedUrl.startsWith('http://') ||
          resolvedUrl.startsWith('https://');

      controller = isNetwork
          ? VideoPlayerController.networkUrl(
              Uri.parse(resolvedUrl),
              httpHeaders: const <String, String>{'Accept': '*/*'},
            )
          : VideoPlayerController.asset(resolvedUrl);

      await controller.initialize().timeout(_initializeTimeout);

      if (!mounted) {
        controller.dispose();
        return;
      }

      await controller.setLooping(widget.loop);
      await controller.setVolume(_isMuted ? 0 : 1);

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });

      if (widget.autoPlay && _isVisible) {
        await controller.play();
      }
    } catch (e) {
      controller?.dispose();
      if (!mounted) return;

      final msg = e is TimeoutException
          ? 'Video load timed out'
          : 'Failed to load video';
      setState(() {
        _hasError = true;
        _isInitializing = false;
        _errorMessage = msg;
      });
    }
  }

  Future<void> _retry() async {
    if (!mounted) return;
    if (_retryCount >= _maxRetries) return;
    _retryCount += 1;

    _disposeController();
    await _initAndMaybePlay();
  }

  Future<void> _onVisibilityChanged(VisibilityInfo info) async {
    if (!mounted) return;
    final nowVisible = info.visibleFraction >= _playVisibilityThreshold;
    if (nowVisible == _isVisible) return;
    _isVisible = nowVisible;

    final controller = _controller;
    if (controller == null) {
      if (nowVisible && widget.autoPlay) {
        await _initAndMaybePlay();
      }
      return;
    }

    if (nowVisible) {
      if (!controller.value.isPlaying) {
        await controller.play();
      }
    } else {
      if (controller.value.isPlaying) {
        await controller.pause();
      }
    }
    if (mounted) setState(() {});
  }

  Future<void> _toggleMute() async {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized) return;

    setState(() => _isMuted = !_isMuted);
    await controller.setVolume(_isMuted ? 0 : 1);
  }

  void _disposeController() {
    final c = _controller;
    _controller = null;
    c?.dispose();
  }

  @override
  void dispose() {
    _disposeController();
    super.dispose();
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Icon(
          Icons.play_circle_filled_rounded,
          size: 56,
          color: Colors.white70,
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.25),
        child: const Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorOverlay() {
    return Positioned.fill(
      child: Container(
        color: Colors.black.withOpacity(0.55),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, color: Colors.white70, size: 30),
              const SizedBox(height: 10),
              Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 13),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 14),
              OutlinedButton.icon(
                onPressed: _retry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Retry'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMuteButton() {
    return Positioned(
      right: 10,
      bottom: 10,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.45),
          shape: BoxShape.circle,
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Icon(
            _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
            color: Colors.white,
            size: 20,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final effectiveAspectRatio =
        (controller != null &&
            controller.value.isInitialized &&
            controller.value.aspectRatio > 0)
        ? controller.value.aspectRatio
        : widget.aspectRatio;

    return VisibilityDetector(
      key: ValueKey('feed_video_${widget.videoUrl}'),
      onVisibilityChanged: (info) {
        unawaited(_onVisibilityChanged(info));
      },
      child: RepaintBoundary(
        child: AspectRatio(
          aspectRatio: effectiveAspectRatio,
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (controller == null) ...[
                  _buildPlaceholder(),
                ] else ...[
                  if (controller.value.isInitialized)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _toggleMute,
                      child: ColoredBox(
                        color: Colors.black,
                        child: VideoPlayer(controller),
                      ),
                    ),
                ],
                if (_isInitializing) _buildLoadingOverlay(),
                if (_hasError) _buildErrorOverlay(),
                if (controller != null && controller.value.isInitialized && !_hasError)
                  _buildMuteButton(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

