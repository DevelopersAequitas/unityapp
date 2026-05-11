import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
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
  File? _fallbackVideoFile;
  bool _isInitializing = false;
  bool _isDownloadingFallback = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;
  bool _isVisible = false;
  bool _isMuted = false;

  // DEBUG: Store detailed error information
  Object? _lastException;
  String _lastExceptionType = '';
  String? _lastErrorUrl;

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
      print('❌ OptimizedVideoPlayer: Invalid video URL');
      setState(() {
        _hasError = true;
        _errorMessage = 'Invalid video URL';
      });
      return;
    }

    print('\n🎬 OptimizedVideoPlayer: INIT_START - URL: $resolvedUrl');

    setState(() {
      _isInitializing = true;
      _hasError = false;
    });

    VideoPlayerController? controller;

    try {
      final isNetwork =
          resolvedUrl.startsWith('http://') ||
          resolvedUrl.startsWith('https://');

      print(
        '🌐 OptimizedVideoPlayer: Network=$isNetwork, Platform=${Platform.operatingSystem}',
      );

      controller = await _createInitializedController(
        resolvedUrl,
        isNetwork: isNetwork,
      );

      await _attachController(controller);
      print('✅ OptimizedVideoPlayer: READY_TO_PLAY\n');
    } catch (e, stackTrace) {
      if (!mounted) return;

      if (_shouldTryLocalFallback(e)) {
        print('↩️ OptimizedVideoPlayer: attempting iOS local-file fallback');

        try {
          final localFile = await _downloadVideoToTemporaryFile(resolvedUrl);
          _fallbackVideoFile = localFile;

          controller?.dispose();
          controller = await _createInitializedController(
            localFile.path,
            isNetwork: false,
            useLocalFile: true,
          );

          await _attachController(controller);
          print('✅ OptimizedVideoPlayer: LOCAL_FILE_FALLBACK_READY\n');
          return;
        } catch (fallbackError, fallbackStackTrace) {
          controller?.dispose();
          _logVideoLoadFailure(
            fallbackError,
            fallbackStackTrace,
            resolvedUrl,
            fallbackAttempt: true,
          );
          return;
        }
      }

      controller?.dispose();
      _logVideoLoadFailure(e, stackTrace, resolvedUrl);
    }
  }

  Future<VideoPlayerController> _createInitializedController(
    String source, {
    required bool isNetwork,
    bool useLocalFile = false,
  }) async {
    final controller = useLocalFile
        ? VideoPlayerController.file(File(source))
        : isNetwork
        ? VideoPlayerController.networkUrl(
            Uri.parse(source),
            httpHeaders: const {'Accept': '*/*'},
          )
        : VideoPlayerController.asset(source);

    print('⏳ OptimizedVideoPlayer: INITIALIZE_START');
    await controller.initialize().timeout(_initializeTimeout);
    print('✅ OptimizedVideoPlayer: INITIALIZE_SUCCESS');

    await controller.setLooping(widget.loop);
    await controller.setVolume(_isMuted ? 0 : 1);

    return controller;
  }

  Future<void> _attachController(VideoPlayerController controller) async {
    if (!mounted) {
      controller.dispose();
      return;
    }

    setState(() {
      _controller = controller;
      _isInitializing = false;
    });

    if (widget.autoPlay && _isVisible) {
      await controller.play();
    }
  }

  bool _shouldTryLocalFallback(Object error) {
    if (!Platform.isIOS) return false;

    final message = error.toString().toLowerCase();
    return message.contains('byterange length mismatch') ||
        message.contains('coremediaerrordomain error -12939') ||
        message.contains('operation stopped');
  }

  Future<File> _downloadVideoToTemporaryFile(String url) async {
    if (_isDownloadingFallback) {
      throw StateError('Video fallback download already in progress');
    }

    _isDownloadingFallback = true;
    try {
      final response = await http.get(
        Uri.parse(url),
        headers: const {'Accept': '*/*'},
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw HttpException(
          'Unexpected HTTP ${response.statusCode} while downloading video',
        );
      }

      final tempDir = await getTemporaryDirectory();
      final file = File(
        '${tempDir.path}/optimized_video_${DateTime.now().microsecondsSinceEpoch}.mp4',
      );
      await file.writeAsBytes(response.bodyBytes, flush: true);
      return file;
    } finally {
      _isDownloadingFallback = false;
    }
  }

  void _logVideoLoadFailure(
    Object error,
    StackTrace stackTrace,
    String resolvedUrl, {
    bool fallbackAttempt = false,
  }) {
    // AGGRESSIVE DEBUG PRINTING
    print('\n');
    print('╔════════════════════════════════════════════════════════════════');
    print('║ 🎬 VIDEO_PLAYER CATCH BLOCK');
    print('╠════════════════════════════════════════════════════════════════');
    print('║ ❌ EXCEPTION TYPE: ${error.runtimeType}');
    print('║ 📝 EXCEPTION MESSAGE: ${error.toString()}');
    print('║ 🔄 RETRY ATTEMPT: ${_retryCount + 1}/$_maxRetries');
    print('║ 🌐 PLATFORM: ${Platform.operatingSystem}');
    print('║ 🎯 VIDEO URL: $resolvedUrl');
    if (fallbackAttempt) {
      print('║ ↩️ FALLBACK: local file download');
    }
    print('╠════════════════════════════════════════════════════════════════');
    print('║ 📍 STACK TRACE:');
    print(stackTrace.toString());
    print(
      '╚════════════════════════════════════════════════════════════════\n',
    );

    _lastException = error;
    _lastExceptionType = error.runtimeType.toString();
    _lastErrorUrl = resolvedUrl;

    setState(() {
      _hasError = true;
      _isInitializing = false;
      _errorMessage = error is TimeoutException
          ? 'Video load timed out'
          : 'Failed to load video';
    });
  }

  Future<void> _retry() async {
    if (_retryCount >= _maxRetries) {
      print(
        '\n❌ RETRY FAILED: Max retries exceeded ($_retryCount >= $_maxRetries)\n',
      );
      return;
    }
    _retryCount++;

    // AGGRESSIVE DEBUG PRINTING - ALWAYS SHOW WHEN RETRY BUTTON CLICKED
    print('\n');
    print('╔════════════════════════════════════════════════════════════════');
    print('║ 🎬 VIDEO_PLAYER MANUAL RETRY INITIATED');
    print('╠════════════════════════════════════════════════════════════════');
    print('║ 🔄 ATTEMPT: $_retryCount/$_maxRetries');
    print('║ 🌐 PLATFORM: ${Platform.operatingSystem}');
    print('║ 🎯 VIDEO URL: $_lastErrorUrl');
    print('║ 📝 LAST_ERROR: $_lastException');
    print(
      '╚════════════════════════════════════════════════════════════════\n',
    );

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

    if (mounted) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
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

    final localFile = _fallbackVideoFile;
    _fallbackVideoFile = null;
    if (localFile != null) {
      unawaited(localFile.delete());
    }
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
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error, color: Colors.white, size: 32),
              const SizedBox(height: 12),
              Text(
                _errorMessage,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                textAlign: TextAlign.center,
              ),
              // DEBUG: Show exception details
              if (_lastExceptionType.isNotEmpty)
                Column(
                  children: [
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: Colors.red.shade700,
                          width: 1,
                        ),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.red.withValues(alpha: 0.1),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🔴 DEBUG INFO:',
                            style: TextStyle(
                              color: Colors.red.shade300,
                              fontWeight: FontWeight.bold,
                              fontSize: 11,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Exception: $_lastExceptionType',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 9,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Error: ${_lastException.toString().substring(0, math.min(60, _lastException.toString().length))}...',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 9,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Platform: ${Platform.operatingSystem}',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 9,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Retry: $_retryCount/$_maxRetries',
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 9,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _retry,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
                child: const Text("Retry"),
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
            size: 20,
          ),
        ),
      ),
    );
  }

  Widget _buildPlayPauseOverlay() {
    final controller = _controller;
    if (controller == null) return const SizedBox.shrink();

    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Skip Backward
          _buildControlButton(
            icon: Icons.replay_10_rounded,
            onTap: () {
              final newPos =
                  controller.value.position - const Duration(seconds: 10);
              controller.seekTo(
                newPos < Duration.zero ? Duration.zero : newPos,
              );
            },
          ),
          const SizedBox(width: 32),
          // Play/Pause
          _buildControlButton(
            icon: controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
            size: 48,
            onTap: () {
              setState(() {
                controller.value.isPlaying
                    ? controller.pause()
                    : controller.play();
              });
            },
          ),
          const SizedBox(width: 32),
          // Skip Forward
          _buildControlButton(
            icon: Icons.forward_10_rounded,
            onTap: () {
              final newPos =
                  controller.value.position + const Duration(seconds: 10);
              controller.seekTo(newPos);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required VoidCallback onTap,
    double size = 32,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.black26,
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: size),
      ),
    );
  }

  Widget _buildBottomScrim() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: 60,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.black54, Colors.transparent],
          ),
        ),
      ),
    );
  }

  Widget _buildTimeLabels() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized)
      return const SizedBox.shrink();

    return Positioned(
      left: 10,
      bottom: 12,
      child: Text(
        '${_formatDuration(controller.value.position)} / ${_formatDuration(controller.value.duration)}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  String _formatDuration(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    final seconds = twoDigits(duration.inSeconds.remainder(60));
    return '$minutes:$seconds';
  }

  Widget _buildProgressBar() {
    final controller = _controller;
    if (controller == null || !controller.value.isInitialized)
      return const SizedBox.shrink();

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: VideoProgressIndicator(
        controller,
        allowScrubbing: true,
        colors: const VideoProgressColors(
          playedColor: Colors.blue,
          bufferedColor: Colors.white24,
          backgroundColor: Colors.transparent,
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
                    !_hasError) ...[
                  _buildPlayPauseOverlay(),
                  _buildBottomScrim(),
                  _buildMuteButton(),
                  _buildTimeLabels(),
                  _buildProgressBar(),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
