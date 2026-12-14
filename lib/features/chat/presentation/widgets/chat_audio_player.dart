import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

class ChatAudioPlayer extends StatefulWidget {
  final String audioUrl;
  final bool isMine;

  const ChatAudioPlayer({
    super.key,
    required this.audioUrl,
    required this.isMine,
  });

  @override
  State<ChatAudioPlayer> createState() => _ChatAudioPlayerState();
}

class _ChatAudioPlayerState extends State<ChatAudioPlayer> {
  VideoPlayerController? _controller;
  bool _isPlaying = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  late Future<void> _ready;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ready = _initAudio();
  }

  @override
  void didUpdateWidget(ChatAudioPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.audioUrl == oldWidget.audioUrl) return;
    _controller?.dispose();
    _controller = null;
    _position = _duration = Duration.zero;
    _isPlaying = false;
    _ready = _initAudio();
  }

  Future<void> _initAudio() async {
    VideoPlayerController? player;
    try {
      final url = widget.audioUrl;
      final current = url.startsWith('http')
          ? VideoPlayerController.networkUrl(Uri.parse(url))
          : VideoPlayerController.file(File(url));
      player = _controller = current;
      await current.initialize();
      if (!mounted || current != _controller) return;
      setState(() => _duration = current.value.duration);
      current.addListener(() {
        if (!mounted || current != _controller) return;
        final value = current.value;
        final playing = value.isPlaying && !value.isCompleted;
        if (playing == _isPlaying && value.position == _position) return;
        setState(() {
          _isPlaying = playing;
          _position = value.position;
        });
      });
    } catch (_) {
      if (mounted && _controller == player) {
        _controller = null;
        await player?.dispose();
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _togglePlay() async {
    if (_busy) return;
    _busy = true;
    final url = widget.audioUrl;
    try {
      if (_controller == null || _controller!.value.hasError) {
        _controller?.dispose();
        _ready = _initAudio();
      }
      await _ready;
      if (!mounted || url != widget.audioUrl) return;
      final player = _controller;
      if (player == null) throw StateError('Audio unavailable');
      if (_isPlaying) {
        await player.pause();
      } else {
        if (player.value.isCompleted || player.value.position >= player.value.duration) {
          await player.seekTo(Duration.zero);
        }
        if (mounted && player == _controller) await player.play();
      }
    } catch (_) {
      if (mounted && widget.audioUrl == url) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not play voice note. Tap to retry.')),
        );
      }
    } finally {
      _busy = false;
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString();
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final progress = _duration.inMilliseconds > 0
        ? (_position.inMilliseconds / _duration.inMilliseconds).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: widget.isMine
            ? Colors.black.withValues(alpha: 0.08)
            : (isDark
                ? Colors.white.withValues(alpha: 0.06)
                : const Color(0xFFF1F5F9)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: _togglePlay,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: AppColor.primaryBlue,
                shape: BoxShape.circle,
              ),
              child: Icon(
                _isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 3,
                    backgroundColor: widget.isMine
                        ? (isDark
                            ? Colors.white24
                            : AppColor.primaryBlue.withValues(alpha: 0.2))
                        : (isDark
                            ? Colors.white12
                            : AppColor.lightBorder),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      widget.isMine
                          ? (isDark ? Colors.white : AppColor.primaryBlue)
                          : AppColor.primaryBlue,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _isPlaying
                          ? _formatDuration(_position)
                          : _formatDuration(_duration),
                      style: AppTypography.bodySmall.copyWith(
                        fontSize: 10,
                        color: widget.isMine
                            ? (isDark
                                ? Colors.white.withValues(alpha: 0.8)
                                : AppColor.lightTextSecondary)
                            : (isDark
                                ? AppColor.darkTextSecondary
                                : AppColor.lightTextSecondary),
                      ),
                    ),
                    const Icon(
                      Icons.graphic_eq_rounded,
                      size: 14,
                      color: AppColor.primaryBlue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
