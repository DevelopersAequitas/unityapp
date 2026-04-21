import 'dart:async';

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:unity/widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';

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
  static const Duration _initializeTimeout = Duration(seconds: 15);
  static const Duration _playTimeout = Duration(seconds: 10);

  BetterPlayerController? _controller;
  bool _isInitializing = true;
  bool _isBuffering = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;
  bool _isRetryScheduled = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    setState(() {
      _isInitializing = true;
      _isBuffering = false;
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

    BetterPlayerController? controller;
    try {
      if (kDebugMode) {
        // Helpful for verifying url normalization during development.
        print(
          'EventGalleryVideoFullScreen init url=${widget.videoUrl} resolved=$resolvedUrl',
        );
        print(
          'EventGalleryVideoFullScreen authHeaderPresent=${widget.headers.containsKey('Authorization')}',
        );
      }

      final headers = <String, String>{...widget.headers};
      // Ensure the server returns the raw video bytes (some backends
      // may otherwise respond with JSON/error HTML).
      headers.putIfAbsent('Accept', () => '*/*');

      final dataSource = BetterPlayerDataSource(
        BetterPlayerDataSourceType.network,
        resolvedUrl,
        headers: headers,
        cacheConfiguration: const BetterPlayerCacheConfiguration(
          useCache: true,
          preCacheSize: 8 * 1024 * 1024,
          maxCacheSize: 800 * 1024 * 1024,
          maxCacheFileSize: 200 * 1024 * 1024,
        ),
      );

      final config = BetterPlayerConfiguration(
        // Avoid double-initialization issues by controlling autoplay ourselves.
        autoPlay: false,
        looping: false,
        handleLifecycle: true,
        fit: BoxFit.contain,
        placeholder: widget.placeholder,
        showPlaceholderUntilPlay: true,
        controlsConfiguration: const BetterPlayerControlsConfiguration(
          showControls: true,
          showControlsOnInitialize: true,
          // We already present the route in fullscreen; keeping the button off
          // reduces edge-case native behavior.
          enableFullscreen: false,
          enableProgressBar: true,
          enableProgressBarDrag: true,
          enableProgressText: true,
          enablePlayPause: true,
          enableMute: true,
          enableSkips: false,
          enableRetry: false,
        ),
      );

      controller = BetterPlayerController(config);
      controller.addEventsListener(_onPlayerEvent);

      await controller.setupDataSource(dataSource).timeout(_initializeTimeout);

      if (!mounted) {
        controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });

      // Start playback once setup completes.
      await controller.play().timeout(_playTimeout);
    } catch (e) {
      controller?.dispose();
      if (!mounted) return;

      final msg = switch (e) {
        TimeoutException() => 'Timeout while starting playback',
        _ => e.toString(),
      };

      setState(() {
        _hasError = true;
        _isInitializing = false;
        _isBuffering = false;
        _errorMessage =
            (msg.trim().isNotEmpty ? msg.trim() : 'Failed to load video') +
            (widget.headers.isEmpty ? '' : '\nAuth: provided');
      });

      if (_retryCount < _maxRetries) {
        _scheduleAutoRetry();
      }
    }
  }

  void _onPlayerEvent(BetterPlayerEvent event) {
    if (!mounted) return;

    switch (event.betterPlayerEventType) {
      case BetterPlayerEventType.bufferingStart:
        setState(() {
          _isBuffering = true;
        });
        break;
      case BetterPlayerEventType.bufferingEnd:
      case BetterPlayerEventType.initialized:
        setState(() {
          _isBuffering = false;
          _isInitializing = false;
        });
        break;
      case BetterPlayerEventType.exception:
        final exceptionMsg = event.parameters?['exception']?.toString();
        final paramsFallback =
            (event.parameters != null && event.parameters!.isNotEmpty)
            ? event.parameters.toString()
            : '';
        final msg = (exceptionMsg?.trim().isNotEmpty == true)
            ? exceptionMsg!.trim()
            : (paramsFallback.trim().isNotEmpty ? paramsFallback.trim() : '');

        setState(() {
          _hasError = true;
          _isBuffering = false;
          _isInitializing = false;
          _errorMessage =
              (msg.isNotEmpty ? msg : 'Failed to load video') +
              (widget.headers.isEmpty ? '' : '\nAuth: provided');
        });

        _scheduleAutoRetry();
        break;
      default:
        break;
    }
  }

  void _scheduleAutoRetry() {
    if (_isRetryScheduled) return;
    if (_retryCount >= _maxRetries) return;

    _isRetryScheduled = true;
    final delay = Duration(milliseconds: 450 * (_retryCount + 1));

    Future<void>.delayed(delay, () async {
      if (!mounted) return;
      _isRetryScheduled = false;
      await _retry();
    });
  }

  Future<void> _retry() async {
    _retryCount += 1;
    if (_retryCount > _maxRetries) return;

    setState(() {
      _hasError = false;
      _isInitializing = true;
      _isBuffering = false;
      _errorMessage = '';
    });

    _controller?.dispose();
    _controller = null;
    await _init();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: SharedAppBar(
        backgroundColor: Colors.black.withOpacity(0.6),
        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Video',
          style: AppTypography.titleSmall.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: Center(
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_controller != null) BetterPlayer(controller: _controller!),
            if (_isInitializing || _isBuffering)
              Container(
                color: Colors.black.withOpacity(0.25),
                child: const Center(
                  child: SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: AppColor.buttonbackgroundcolor,
                    ),
                  ),
                ),
              ),
            if (_hasError)
              Container(
                color: Colors.black.withOpacity(0.55),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.white70,
                          size: 28,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          _errorMessage.isNotEmpty
                              ? _errorMessage
                              : 'Failed to load video',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodySmall.copyWith(
                            color: Colors.white70,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _retry,
                          icon: const Icon(Icons.play_arrow_rounded),
                          label: const Text('Play'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: Colors.white54),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
