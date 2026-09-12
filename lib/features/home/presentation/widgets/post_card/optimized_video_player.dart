import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:unity/services/auth_storage.dart';
import 'package:unity/services/video_cache_service.dart';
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

    final isNetwork =
        resolvedUrl.startsWith('http://') ||
        resolvedUrl.startsWith('https://');

    if (!isNetwork) {
      // Local files or assets
      try {
        final filePath = resolvedUrl.replaceFirst('file://', '');
        final isFile = resolvedUrl.startsWith('file://') ||
            resolvedUrl.startsWith('/data/') ||
            resolvedUrl.startsWith('/storage/') ||
            resolvedUrl.startsWith('/var/') ||
            RegExp(r'^[a-zA-Z]:[/\\]').hasMatch(filePath) ||
            File(filePath).existsSync();

        VideoPlayerController controller;
        if (isFile) {
          final file = File(filePath);
          File mediaFile = file;
          final pathLower = file.path.toLowerCase();
          if (file.existsSync() &&
              !pathLower.endsWith('.mp4') &&
              !pathLower.endsWith('.mov') &&
              !pathLower.endsWith('.m4v') &&
              !pathLower.endsWith('.webm') &&
              !pathLower.endsWith('.mkv')) {
            final mp4File = File('${file.path}.mp4');
            if (!mp4File.existsSync() || mp4File.lengthSync() != file.lengthSync()) {
              try {
                file.copySync(mp4File.path);
              } catch (_) {}
            }
            if (mp4File.existsSync()) {
              mediaFile = mp4File;
            }
          }
          controller = VideoPlayerController.file(mediaFile);
        } else {
          controller = VideoPlayerController.asset(resolvedUrl);
        }

        _videoPlayerController = controller;
        await controller.initialize();
        await _setupChewieController(controller);
      } catch (e) {
        debugPrint('OptimizedVideoPlayer local video error: $e');
        if (mounted) setState(() => _hasError = true);
      }
      return;
    }

    // Network URLs - Resilient 3-Phase Playback Pipeline
    VideoPlayerController? controller;

    // Phase 1: Try playing from local cache if previously cached or prefetched.
    // Extremely fast, offline-friendly, and bypasses all network errors.
    try {
      final File? cachedFile = await VideoCacheService.instance.getCachedFile(resolvedUrl);
      if (cachedFile != null && await cachedFile.exists()) {
        if (kDebugMode) {
          debugPrint('VIDEO_FEED_PLAYER: Playing from local cache: ${cachedFile.path}');
        }
        controller = VideoPlayerController.file(cachedFile);
        await controller.initialize();
      }
    } catch (e) {
      debugPrint('VIDEO_FEED_PLAYER: Cache load failed, falling back to stream: $e');
      await controller?.dispose();
      controller = null;
    }

    final token = await AuthStorage().getToken();
    final Map<String, String> authHeaders = {
      'Accept': '*/*',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };

    // Phase 2: Live Network Stream (With Auth token headers)
    if (controller == null) {
      try {
        if (kDebugMode) {
          debugPrint('VIDEO_FEED_PLAYER: Phase 2 - Network Streaming: $resolvedUrl');
        }
        controller = VideoPlayerController.networkUrl(
          Uri.parse(resolvedUrl),
          httpHeaders: authHeaders,
        );
        await controller.initialize();
      } catch (e) {
        debugPrint('VIDEO_FEED_PLAYER: Phase 2 stream failed: $e');
        await controller?.dispose();
        controller = null;
      }
    }

    // Phase 2b: Live Network Stream WITHOUT custom headers
    // (Crucial for S3 signed URLs, public CDNs, and media servers that reject Bearer tokens)
    if (controller == null && authHeaders.containsKey('Authorization')) {
      try {
        if (kDebugMode) {
          debugPrint('VIDEO_FEED_PLAYER: Phase 2b - Unauthenticated Streaming: $resolvedUrl');
        }
        controller = VideoPlayerController.networkUrl(
          Uri.parse(resolvedUrl),
        );
        await controller.initialize();
      } catch (e) {
        debugPrint('VIDEO_FEED_PLAYER: Phase 2b stream failed: $e');
        await controller?.dispose();
        controller = null;
      }
    }

    // Phase 3: Resilient Cache Download and Local Playback Fallback
    if (controller == null) {
      try {
        if (kDebugMode) {
          debugPrint('VIDEO_FEED_PLAYER: Phase 3 - Downloading whole file: $resolvedUrl');
        }
        File downloadedFile;
        try {
          downloadedFile = await VideoCacheService.instance.getOrDownloadFile(
            resolvedUrl,
            headers: authHeaders,
            timeout: const Duration(seconds: 25),
          );
        } catch (_) {
          downloadedFile = await VideoCacheService.instance.getOrDownloadFile(
            resolvedUrl,
            timeout: const Duration(seconds: 25),
          );
        }
        if (await downloadedFile.exists()) {
          controller = VideoPlayerController.file(downloadedFile);
          await controller.initialize();
        } else {
          throw Exception('File download failed');
        }
      } catch (e) {
        debugPrint('VIDEO_FEED_PLAYER: Phase 3 download fallback failed: $e');
        await controller?.dispose();
        controller = null;
      }
    }

    // All phases failed
    if (controller == null) {
      if (mounted) {
        setState(() {
          _hasError = true;
        });
      }
      return;
    }

    _videoPlayerController = controller;
    await _setupChewieController(controller);
  }

  Future<void> _setupChewieController(VideoPlayerController controller) async {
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

    if (widget.autoPlay) {
      try {
        await controller.play();
      } catch (e) {
        debugPrint('OptimizedVideoPlayer play error: $e');
      }
    }

    if (mounted) {
      setState(() {
        _isInitialized = true;
      });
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
