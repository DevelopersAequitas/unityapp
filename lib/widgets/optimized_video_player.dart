import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:visibility_detector/visibility_detector.dart';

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
    if (_controller != null) return;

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
    });

    VideoPlayerController? controller;

    try {
      final isNetwork =
          resolvedUrl.startsWith('http://') ||
          resolvedUrl.startsWith('https://');

      controller = isNetwork
          ? VideoPlayerController.networkUrl(
              Uri.parse(resolvedUrl),
              httpHeaders: const {'Accept': '*/*'},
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

      setState(() {
        _hasError = true;
        _isInitializing = false;
        _errorMessage = e is TimeoutException
            ? 'Video load timed out'
            : 'Failed to load video';
      });
    }
  }

  Future<void> _retry() async {
    if (_retryCount >= _maxRetries) return;
    _retryCount++;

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
        child: Icon(Icons.play_circle_fill, color: Colors.white70, size: 56),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return const Positioned.fill(
      child: Center(child: CircularProgressIndicator(color: Colors.white)),
    );
  }

  Widget _buildErrorOverlay() {
    return Positioned.fill(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error, color: Colors.white),
            const SizedBox(height: 8),
            Text(_errorMessage, style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: _retry, child: const Text("Retry")),
          ],
        ),
      ),
    );
  }

  Widget _buildMuteButton() {
    return Positioned(
      right: 10,
      bottom: 10,
      child: GestureDetector(
        onTap: _toggleMute,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.black45,
            borderRadius: BorderRadius.circular(50),
          ),
          child: Icon(
            _isMuted ? Icons.volume_off : Icons.volume_up,
            color: Colors.white,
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
      key: ValueKey(widget.videoUrl),
      onVisibilityChanged: (info) {
        _onVisibilityChanged(info);
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;

          // 🔥 important fix for GPU stride issues
          final height = (width / effectiveAspectRatio).floorToDouble();

          return SizedBox(
            width: width,
            height: height,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (controller == null)
                  _buildPlaceholder()
                else if (controller.value.isInitialized)
                  GestureDetector(
                    onTap: _toggleMute,
                    child: ClipRect(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: controller.value.size.width,
                          height: controller.value.size.height,
                          child: Transform.scale(
                            scale: 1.01, // 🔥 key fix
                            child: VideoPlayer(controller),
                          ),
                        ),
                      ),
                    ),
                  ),

                if (_isInitializing) _buildLoadingOverlay(),
                if (_hasError) _buildErrorOverlay(),

                if (controller != null &&
                    controller.value.isInitialized &&
                    !_hasError)
                  _buildMuteButton(),
              ],
            ),
          );
        },
      ),
    );
  }
}
