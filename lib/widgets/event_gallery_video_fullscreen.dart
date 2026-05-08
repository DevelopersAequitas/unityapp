import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:better_player_plus/better_player_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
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
  static const int _maxRetries = 5;
  static const Duration _iosInitializeTimeout = Duration(seconds: 30);
  static const Duration _iosPlayTimeout = Duration(seconds: 20);
  static const Duration _androidInitializeTimeout = Duration(seconds: 15);
  static const Duration _androidPlayTimeout = Duration(seconds: 10);

  BetterPlayerController? _controller;
  bool _isInitializing = true;
  bool _isBuffering = false;
  bool _hasError = false;
  String _errorMessage = '';
  int _retryCount = 0;
  bool _isRetryScheduled = false;

  // DEBUG: Store detailed error information
  Object? _lastException;
  String _lastExceptionType = '';

  Duration get _initializeTimeout =>
      Platform.isIOS ? _iosInitializeTimeout : _androidInitializeTimeout;

  Duration get _playTimeout =>
      Platform.isIOS ? _iosPlayTimeout : _androidPlayTimeout;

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
    final debugId = DateTime.now().millisecondsSinceEpoch;
    _debugPrint('🎬 [POINTER-$debugId] VIDEO_INIT_START');

    setState(() {
      _isInitializing = true;
      _isBuffering = false;
      _hasError = false;
      _errorMessage = '';
    });

    final resolvedUrl = MediaUrlUtils.resolveMediaUrl(widget.videoUrl);
    _debugPrint('📍 [POINTER-$debugId] URL_RESOLVED: $resolvedUrl');

    if (resolvedUrl.isEmpty) {
      _debugPrint('❌ [POINTER-$debugId] ERROR: Invalid URL');
      setState(() {
        _hasError = true;
        _isInitializing = false;
        _errorMessage = 'Invalid video URL';
      });
      return;
    }

    BetterPlayerController? controller;
    try {
      _debugPrint(
        '🔍 [POINTER-$debugId] PLATFORM_INFO: ${Platform.operatingSystem} (iOS: ${Platform.isIOS}, timeout: $_initializeTimeout)',
      );

      final headers = <String, String>{...widget.headers};
      headers.putIfAbsent('Accept', () => '*/*');

      // iOS-specific headers for better compatibility
      if (Platform.isIOS) {
        headers['Content-Type'] = 'video/mp4';
        headers['Accept-Ranges'] = 'bytes';
        headers['Connection'] = 'keep-alive';
        _debugPrint('📌 [POINTER-$debugId] iOS-SPECIFIC_HEADERS_ADDED');
      }

      _debugPrint(
        '🔐 [POINTER-$debugId] AUTH_HEADER: ${widget.headers.containsKey('Authorization')}',
      );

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

      _debugPrint('⚙️ [POINTER-$debugId] DATASOURCE_CREATED');

      final config = BetterPlayerConfiguration(
        autoPlay: false,
        looping: false,
        handleLifecycle: true,
        fit: BoxFit.contain,
        placeholder: widget.placeholder,
        showPlaceholderUntilPlay: true,
        controlsConfiguration: const BetterPlayerControlsConfiguration(
          showControls: true,
          showControlsOnInitialize: true,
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

      _debugPrint(
        '⏳ [POINTER-$debugId] SETUP_DATASOURCE_START (timeout: $_initializeTimeout)',
      );
      await controller.setupDataSource(dataSource).timeout(_initializeTimeout);
      _debugPrint('✅ [POINTER-$debugId] SETUP_DATASOURCE_COMPLETE');

      if (!mounted) {
        _debugPrint('⚠️ [POINTER-$debugId] WIDGET_UNMOUNTED_DURING_SETUP');
        controller.dispose();
        return;
      }

      setState(() {
        _controller = controller;
        _isInitializing = false;
      });

      _debugPrint('▶️ [POINTER-$debugId] PLAY_START (timeout: $_playTimeout)');
      // Start playback once setup completes.
      await controller.play().timeout(_playTimeout);
      _debugPrint('✅ [POINTER-$debugId] PLAY_SUCCESS - VIDEO_INIT_COMPLETE');
    } catch (e, stackTrace) {
      controller?.dispose();
      if (!mounted) return;

      final msg = switch (e) {
        TimeoutException() =>
          'Timeout while ${Platform.isIOS ? 'initializing on iOS' : 'starting'} playback',
        _ => e.toString(),
      };

      // AGGRESSIVE DEBUG PRINTING - ALWAYS SHOW THESE
      print('\n');
      print(
        '╔════════════════════════════════════════════════════════════════',
      );
      print('║ 🎬 VIDEO_LOADER CATCH BLOCK [POINTER-$debugId]');
      print(
        '╠════════════════════════════════════════════════════════════════',
      );
      print('║ ❌ EXCEPTION TYPE: ${e.runtimeType}');
      print('║ 📝 EXCEPTION MESSAGE: $msg');
      print('║ 📋 FULL EXCEPTION: $e');
      print('║ 🔄 RETRY ATTEMPT: ${_retryCount + 1}/$_maxRetries');
      print(
        '║ 🌐 PLATFORM: ${Platform.operatingSystem} (iOS: ${Platform.isIOS})',
      );
      print('║ ⏰ TIMEOUTS - Init: $_initializeTimeout, Play: $_playTimeout');
      print(
        '╠════════════════════════════════════════════════════════════════',
      );
      print('║ 📍 STACK TRACE:');
      print(stackTrace.toString());
      print(
        '╚════════════════════════════════════════════════════════════════\n',
      );

      // Store error details for UI display
      _lastException = e;
      _lastExceptionType = e.runtimeType.toString();

      _debugPrint(
        '❌ [POINTER-$debugId] ERROR_IN_CATCH: ${e.runtimeType} - $msg',
      );
      _debugPrint(
        '🔄 [POINTER-$debugId] RETRY_COUNT: ${_retryCount + 1}/$_maxRetries',
      );

      setState(() {
        _hasError = true;
        _isInitializing = false;
        _isBuffering = false;
        _errorMessage =
            (msg.trim().isNotEmpty ? msg.trim() : 'Failed to load video') +
            (widget.headers.isEmpty ? '' : '\nAuth: provided') +
            (Platform.isIOS
                ? '\n(iOS - retry ${_retryCount + 1}/${_maxRetries})'
                : '');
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
        _debugPrint('⏸️ [PLAYER-EVENT] BUFFERING_START');
        setState(() {
          _isBuffering = true;
        });
        break;
      case BetterPlayerEventType.bufferingEnd:
      case BetterPlayerEventType.initialized:
        _debugPrint('📹 [PLAYER-EVENT] INITIALIZED/BUFFERING_END');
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

        // AGGRESSIVE PLAYER EXCEPTION DEBUG
        print(
          '\n╔════════════════════════════════════════════════════════════════',
        );
        print('║ 💥 PLAYER EXCEPTION EVENT');
        print(
          '╠════════════════════════════════════════════════════════════════',
        );
        print('║ Message: $msg');
        print('║ Full Parameters: ${event.parameters}');
        print('║ Retry Count: ${_retryCount + 1}/$_maxRetries');
        print(
          '╚════════════════════════════════════════════════════════════════\n',
        );

        _debugPrint('💥 [PLAYER-EVENT] EXCEPTION: $msg');

        // Store exception details
        _lastException = msg;
        _lastExceptionType = 'PlayerException';

        setState(() {
          _hasError = true;
          _isBuffering = false;
          _isInitializing = false;
          _errorMessage =
              (msg.isNotEmpty ? msg : 'Failed to load video') +
              (widget.headers.isEmpty ? '' : '\nAuth: provided') +
              (Platform.isIOS
                  ? '\n(iOS - retry ${_retryCount + 1}/${_maxRetries})'
                  : '');
        });

        _scheduleAutoRetry();
        break;
      default:
        _debugPrint('📡 [PLAYER-EVENT] ${event.betterPlayerEventType}');
        break;
    }
  }

  void _scheduleAutoRetry() {
    if (_isRetryScheduled) {
      _debugPrint('⚠️ [RETRY] ALREADY_SCHEDULED - skipping duplicate');
      return;
    }
    if (_retryCount >= _maxRetries) {
      print(
        '\n❌ AUTO_RETRY DISABLED: Max retries reached ($_retryCount/$_maxRetries)\n',
      );
      _debugPrint('❌ [RETRY] MAX_RETRIES_REACHED: $_retryCount/$_maxRetries');
      return;
    }

    _isRetryScheduled = true;
    final delay = Duration(milliseconds: 450 * (_retryCount + 1));

    print('\n⏰ AUTO_RETRY SCHEDULED');
    print('   Attempt: ${_retryCount + 1}/$_maxRetries');
    print('   Delay: ${delay.inMilliseconds}ms\n');

    _debugPrint(
      '⏰ [RETRY] SCHEDULED: retry ${_retryCount + 1}/$_maxRetries after ${delay.inMilliseconds}ms',
    );

    Future<void>.delayed(delay, () async {
      if (!mounted) return;
      _isRetryScheduled = false;
      await _retry();
    });
  }

  Future<void> _retry() async {
    _retryCount += 1;

    // AGGRESSIVE DEBUG PRINTING - ALWAYS SHOW WHEN RETRY BUTTON CLICKED
    print('\n');
    print('╔════════════════════════════════════════════════════════════════');
    print('║ 🎬 VIDEO_LOADER MANUAL RETRY INITIATED');
    print('╠════════════════════════════════════════════════════════════════');
    print('║ 🔄 ATTEMPT: $_retryCount/$_maxRetries');
    print(
      '║ 🌐 PLATFORM: ${Platform.operatingSystem} (iOS: ${Platform.isIOS})',
    );
    print('║ 🎯 VIDEO URL: ${widget.videoUrl}');
    print('║ 🔐 AUTH HEADER: ${widget.headers.containsKey('Authorization')}');
    print('║ ⏰ TIMEOUTS - Init: $_initializeTimeout, Play: $_playTimeout');
    print(
      '╚════════════════════════════════════════════════════════════════\n',
    );

    _debugPrint(
      '🔄 [RETRY] START: attempt $_retryCount/$_maxRetries (Platform: ${Platform.operatingSystem})',
    );

    if (_retryCount > _maxRetries) {
      print(
        '❌ RETRY FAILED: Max retries exceeded ($_retryCount > $_maxRetries)\n',
      );
      _debugPrint(
        '❌ [RETRY] EXCEEDED_MAX_RETRIES: $_retryCount > $_maxRetries',
      );
      return;
    }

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

  void _debugPrint(String message) {
    if (kDebugMode) {
      print('🎥 VIDEO_LOADER: $message');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: SharedAppBar(
        backgroundColor: Colors.black.withValues(alpha: 0.6),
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
                color: Colors.black.withValues(alpha: 0.25),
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
                color: Colors.black.withValues(alpha: 0.55),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: SingleChildScrollView(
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
                            maxLines: 4,
                            overflow: TextOverflow.ellipsis,
                          ),
                          // DEBUG: Show exception details
                          if (_lastExceptionType.isNotEmpty)
                            Column(
                              children: [
                                const SizedBox(height: 12),
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    border: Border.all(
                                      color: Colors.red.shade700,
                                      width: 1,
                                    ),
                                    borderRadius: BorderRadius.circular(8),
                                    color: Colors.red.withValues(alpha: 0.1),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        '🔴 DEBUG INFO:',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              color: Colors.red.shade300,
                                              fontWeight: FontWeight.bold,
                                            ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Exception: $_lastExceptionType',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              color: Colors.white60,
                                              fontSize: 10,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Error: ${_lastException.toString().substring(0, math.min(80, _lastException.toString().length))}...',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              color: Colors.white60,
                                              fontSize: 10,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Platform: ${Platform.operatingSystem}',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              color: Colors.white60,
                                              fontSize: 10,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        'Retry: ${_retryCount}/$_maxRetries',
                                        style: AppTypography.labelSmall
                                            .copyWith(
                                              color: Colors.white60,
                                              fontSize: 10,
                                            ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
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
              ),
          ],
        ),
      ),
    );
  }
}
