import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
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

class _OptimizedVideoPlayerState extends State<OptimizedVideoPlayer>
    with AutomaticKeepAliveClientMixin {
  VideoPlayerController? _videoPlayerController;
  ChewieController? _chewieController;
  bool _isInitialized = false;
  bool _hasError = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  @override
  void didUpdateWidget(covariant OptimizedVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.videoUrl != widget.videoUrl) {
      _cleanupControllers();
      setState(() {
        _isInitialized = false;
        _hasError = false;
      });
      _initializePlayer();
    }
  }

  Future<void> _initializePlayer() async {
    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(widget.videoUrl);
    if (resolvedUrl.isEmpty) {
      if (mounted) setState(() => _hasError = true);
      return;
    }

    try {
      final isNetwork =
          resolvedUrl.startsWith('http://') ||
          resolvedUrl.startsWith('https://');

      final controller = isNetwork
          ? VideoPlayerController.networkUrl(
              Uri.parse(resolvedUrl),
              httpHeaders: const {'Accept': '*/*'},
            )
          : VideoPlayerController.asset(resolvedUrl);

      _videoPlayerController = controller;
      await controller.initialize();

      if (!mounted) {
        controller.dispose();
        return;
      }

      await controller.setLooping(widget.loop);
      await controller.setVolume(widget.startMuted ? 0 : 1);

      _chewieController = ChewieController(
        videoPlayerController: controller,
        aspectRatio: controller.value.aspectRatio > 0
            ? controller.value.aspectRatio
            : widget.aspectRatio,
        autoPlay: widget.autoPlay,
        looping: widget.loop,
        allowMuting: true,
        showControls: true,
        autoInitialize: true,
        placeholder: _buildPlaceholder(),
        errorBuilder: (context, errorMessage) => _buildErrorWidget(),
        hideControlsTimer: const Duration(seconds: 3),
        materialProgressColors: ChewieProgressColors(
          playedColor: Colors.blue,
          handleColor: Colors.blue,
          backgroundColor: Colors.white24,
          bufferedColor: Colors.white38,
        ),
      );

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
    } catch (e) {
      debugPrint('OptimizedVideoPlayer error: $e');
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
    }
  }

  void _cleanupControllers() {
    _chewieController?.dispose();
    _chewieController = null;

    _videoPlayerController?.dispose();
    _videoPlayerController = null;
  }

  @override
  void dispose() {
    _cleanupControllers();
    super.dispose();
  }

  Widget _buildPlaceholder() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: CircularProgressIndicator(color: Colors.white),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      color: Colors.black,
      child: const Center(
        child: Icon(Icons.error, color: Colors.white70, size: 42),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);

    Widget childWidget;
    if (_hasError) {
      childWidget = _buildErrorWidget();
    } else if (!_isInitialized || _chewieController == null || _videoPlayerController == null) {
      childWidget = AspectRatio(
        aspectRatio: widget.aspectRatio,
        child: _buildPlaceholder(),
      );
    } else {
      childWidget = AspectRatio(
        aspectRatio: _videoPlayerController!.value.aspectRatio > 0
            ? _videoPlayerController!.value.aspectRatio
            : widget.aspectRatio,
        child: Chewie(controller: _chewieController!),
      );
    }

    return VisibilityDetector(
      key: ValueKey('visibility_video_${widget.videoUrl}'),
      onVisibilityChanged: (visibilityInfo) {
        if (!mounted || _videoPlayerController == null || !_isInitialized) return;
        final visiblePercentage = visibilityInfo.visibleFraction * 100;
        if (visiblePercentage < 40) {
          // Pause when scrolled mostly off screen (less than 40% visible)
          if (_videoPlayerController!.value.isPlaying) {
            _videoPlayerController?.pause();
          }
        } else if (visiblePercentage > 60) {
          // Play when scrolled mostly in view (more than 60% visible)
          if (!_videoPlayerController!.value.isPlaying && widget.autoPlay) {
            _videoPlayerController?.play();
          }
        }
      },
      child: childWidget,
    );
  }
}
