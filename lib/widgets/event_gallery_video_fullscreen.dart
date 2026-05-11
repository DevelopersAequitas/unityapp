import 'dart:async';
import 'dart:io';

import 'package:chewie/chewie.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';
import 'package:video_player/video_player.dart';

class EventGalleryVideoFullScreen extends StatefulWidget {
  const EventGalleryVideoFullScreen({
    super.key,
    required this.videoUrl,
    required this.headers,
    this.placeholder,
  });

  final String videoUrl;
  final Map<String, String> headers;
  final Widget? placeholder;

  @override
  State<EventGalleryVideoFullScreen> createState() =>
      _EventGalleryVideoFullScreenState();
}

class _EventGalleryVideoFullScreenState
    extends State<EventGalleryVideoFullScreen> {
  static const int _maxRetries = 3;

  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isInitializing = true;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );
    _init();
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _isInitializing = true;
      _hasError = false;
      _errorMessage = '';
    });

    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(widget.videoUrl);

    if (resolvedUrl.isEmpty) {
      setState(() {
        _hasError = true;
        _isInitializing = false;
        _errorMessage = 'Invalid video URL';
      });
      return;
    }

    try {
      final uri = Uri.parse(resolvedUrl);

      final headers = <String, String>{...widget.headers};
      headers.putIfAbsent('Accept', () => '*/*');

      if (Platform.isIOS) {
        headers['Accept-Ranges'] = 'bytes';
        headers['Connection'] = 'keep-alive';
      }

      final videoController = VideoPlayerController.networkUrl(
        uri,
        httpHeaders: headers,
      );

      await videoController.initialize().timeout(
        const Duration(seconds: 30),
      );

      if (!mounted) {
        videoController.dispose();
        return;
      }

      final chewieController = ChewieController(
        videoPlayerController: videoController,
        autoPlay: true,
        looping: false,
        aspectRatio: videoController.value.aspectRatio,
        allowFullScreen: false,
        allowMuting: true,
        showControls: true,
        placeholder: widget.placeholder ?? const SizedBox.shrink(),
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.white70, size: 28),
                const SizedBox(height: 10),
                Text(
                  errorMessage,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySmall.copyWith(color: Colors.white70),
                ),
              ],
            ),
          );
        },
      );

      if (!mounted) {
        chewieController.dispose();
        videoController.dispose();
        return;
      }

      setState(() {
        _videoController = videoController;
        _chewieController = chewieController;
        _isInitializing = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      _handleError('Video took too long to load. Please check your connection.');
    } catch (e) {
      if (!mounted) return;
      _handleError(e.toString());
    }
  }

  void _handleError(String message) {
    if (kDebugMode) {
      print('VIDEO_PLAYER_ERROR: $message (retry $_retryCount/$_maxRetries)');
    }

    setState(() {
      _hasError = true;
      _isInitializing = false;
      _errorMessage = message.isNotEmpty ? message : 'Failed to load video';
    });

    if (_retryCount < _maxRetries) {
      final delay = Duration(milliseconds: 800 * (_retryCount + 1));
      Future<void>.delayed(delay, () {
        if (mounted) _retry();
      });
    }
  }

  Future<void> _retry() async {
    _retryCount += 1;
    if (_retryCount > _maxRetries) return;

    _chewieController?.dispose();
    _chewieController = null;
    _videoController?.dispose();
    _videoController = null;

    await _init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          children: [
            Center(child: _buildContent()),
            Positioned(
              top: 4,
              left: 4,
              child: IconButton(
                icon: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isInitializing) {
      return Stack(
        alignment: Alignment.center,
        children: [
          if (widget.placeholder != null)
            AspectRatio(
              aspectRatio: 16 / 9,
              child: widget.placeholder!,
            ),
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: AppColor.buttonbackgroundcolor,
            ),
          ),
        ],
      );
    }

    if (_hasError) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.white70,
              size: 36,
            ),
            const SizedBox(height: 12),
            Text(
              _retryCount >= _maxRetries
                  ? 'Unable to play this video'
                  : 'Loading failed, retrying...',
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(color: Colors.white54),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
            if (_retryCount >= _maxRetries) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                onPressed: () {
                  _retryCount = 0;
                  _retry();
                },
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Try Again'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white54),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 10,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    if (_chewieController != null &&
        _videoController != null &&
        _videoController!.value.isInitialized) {
      return Chewie(controller: _chewieController!);
    }

    return const SizedBox.shrink();
  }
}
