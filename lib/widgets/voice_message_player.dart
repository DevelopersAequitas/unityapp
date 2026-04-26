import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:unity/theme/typography/app_typography.dart';

class VoiceMessagePlayer extends StatefulWidget {
  final String audioUrl;
  final String duration; // Display duration like "0:45"

  const VoiceMessagePlayer({
    super.key,
    required this.audioUrl,
    required this.duration,
  });

  @override
  State<VoiceMessagePlayer> createState() => _VoiceMessagePlayerState();
}

class _VoiceMessagePlayerState extends State<VoiceMessagePlayer> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _currentPosition = Duration.zero;
  Duration _totalDuration = Duration.zero;

  @override
  void initState() {
    super.initState();
    _setupAudioPlayer();
  }

  void _setupAudioPlayer() {
    // Listen to player state changes
    _audioPlayer.onPlayerStateChanged.listen((PlayerState state) {
      if (!mounted) return;
      setState(() {
        _isPlaying = state == PlayerState.playing;
        
        if (state == PlayerState.completed) {
          _isPlaying = false;
          _currentPosition = Duration.zero;
        }

        // If it starts playing or completes/stops, it's no longer loading
        if (state == PlayerState.playing ||
            state == PlayerState.completed ||
            state == PlayerState.stopped ||
            state == PlayerState.paused) {
          _isLoading = false;
        }
      });
    });

    // Listen to current position changes
    _audioPlayer.onPositionChanged.listen((Duration position) {
      if (!mounted) return;
      setState(() {
        _currentPosition = position;
        if (_isLoading) _isLoading = false;
      });
    });

    // Listen to total duration
    _audioPlayer.onDurationChanged.listen((Duration duration) {
      if (!mounted) return;
      setState(() {
        _totalDuration = duration;
      });
    });

    // Listen to completion
    _audioPlayer.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _isPlaying = false;
        _currentPosition = Duration.zero;
        _isLoading = false;
      });
      _audioPlayer.seek(Duration.zero);
    });
  }

  Future<void> _togglePlayPause() async {
    if (_isLoading) return;

    try {
      if (_isPlaying) {
        setState(() => _isLoading = true);
        await _audioPlayer.pause();
      } else {
        setState(() => _isLoading = true);
        final source = UrlSource(widget.audioUrl);

        // If it's the first time, finished, or manually at the end, play from start
        if (_totalDuration == Duration.zero ||
            _currentPosition == Duration.zero ||
            _currentPosition.inMilliseconds >= _totalDuration.inMilliseconds) {
          await _audioPlayer.play(source);
        } else {
          // Resume from pause
          await _audioPlayer.resume();
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to play voice note: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(1, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Calculate progress (0.0 to 1.0)
    final progress = _totalDuration.inMilliseconds > 0
        ? _currentPosition.inMilliseconds / _totalDuration.inMilliseconds
        : 0.0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      decoration: BoxDecoration(color: Colors.transparent),
      width: 240, // A fixed width for the audio bubble like WhatsApp
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Play/Pause button
          GestureDetector(
            onTap: _togglePlayPause,
            child: _isLoading
                ? const SizedBox(
                    width: 40,
                    height: 40,
                    child: Padding(
                      padding: EdgeInsets.all(8.0),
                      child: CircularProgressIndicator(
                        color: Color(0xFF00A884),
                        strokeWidth: 3,
                      ),
                    ),
                  )
                : Icon(
                    _isPlaying
                        ? Icons.pause_circle_filled
                        : Icons.play_circle_filled,
                    color: const Color(
                      0xFF54656F,
                    ), // WhatsApp gray-greenish color
                    size: 40,
                  ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Slider
                SizedBox(
                  height: 20,
                  child: SliderTheme(
                    data: SliderThemeData(
                      trackHeight: 3.0,
                      thumbShape: const RoundSliderThumbShape(
                        enabledThumbRadius: 6,
                      ),
                      overlayShape: const RoundSliderOverlayShape(
                        overlayRadius: 10,
                      ),
                      activeTrackColor: const Color(
                        0xFF00A884,
                      ), // WhatsApp green
                      inactiveTrackColor: Colors.grey.shade300,
                      thumbColor: const Color(0xFF00A884),
                    ),
                    child: Slider(
                      value: progress.clamp(0.0, 1.0),
                      onChanged: (value) async {
                        if (_totalDuration.inMilliseconds > 0) {
                          final newPosition = Duration(
                            milliseconds:
                                (value * _totalDuration.inMilliseconds).round(),
                          );
                          await _audioPlayer.seek(newPosition);
                        }
                      },
                    ),
                  ),
                ),
                // Time display
                Padding(
                  padding: const EdgeInsets.only(left: 8.0, top: 4.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _currentPosition.inSeconds > 0 ||
                                _totalDuration.inSeconds == 0
                            ? _formatDuration(_currentPosition)
                            : _formatDuration(_totalDuration),
                        style: AppTypography.captionSmall.copyWith(
                          fontSize: 11,
                          color: const Color(0xFF54656F),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
