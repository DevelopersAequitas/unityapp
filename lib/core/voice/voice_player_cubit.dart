import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class VoicePlayerState extends Equatable {
  final bool isPlaying;

  /// True from the first Play until the clip can be heard.
  final bool isLoading;
  final bool hasError;
  final Duration position;

  /// Zero until the player reports the real length.
  final Duration duration;
  final double speed;

  const VoicePlayerState({
    this.isPlaying = false,
    this.isLoading = false,
    this.hasError = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.speed = 1,
  });

  VoicePlayerState copyWith({
    bool? isPlaying,
    bool? isLoading,
    bool? hasError,
    Duration? position,
    Duration? duration,
    double? speed,
  }) => VoicePlayerState(
    isPlaying: isPlaying ?? this.isPlaying,
    isLoading: isLoading ?? this.isLoading,
    hasError: hasError ?? this.hasError,
    position: position ?? this.position,
    duration: duration ?? this.duration,
    speed: speed ?? this.speed,
  );

  @override
  List<Object?> get props => [
    isPlaying,
    isLoading,
    hasError,
    position,
    duration,
    speed,
  ];
}

/// Plays one clip from a web address or a file on the device: play, pause and
/// carry on from the same place, drag to any point, jump 10 seconds either
/// way, and play at 1x, 1.5x or 2x.
class VoicePlayerCubit extends Cubit<VoicePlayerState> {
  static const Duration jump = Duration(seconds: 10);
  static const List<double> speeds = [1, 1.5, 2];

  final String source;
  final AudioPlayer _player = AudioPlayer();
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _started = false;
  bool _scrubbing = false;

  VoicePlayerCubit(this.source) : super(const VoicePlayerState()) {
    _subs.addAll([
      _player.onPositionChanged.listen((p) {
        if (!_scrubbing) emit(state.copyWith(position: p, isLoading: false));
      }),
      _player.onDurationChanged.listen(
        (d) => emit(state.copyWith(duration: d)),
      ),
      _player.onPlayerComplete.listen((_) {
        _started = false;
        emit(state.copyWith(isPlaying: false, position: Duration.zero));
      }),
    ]);
  }

  Source get _source =>
      source.startsWith('http') ? UrlSource(source) : DeviceFileSource(source);

  Future<void> toggle() async {
    try {
      if (state.isPlaying) {
        await _player.pause();
        emit(state.copyWith(isPlaying: false));
        return;
      }
      emit(state.copyWith(isLoading: !_started, hasError: false));
      if (_started) {
        await _player.resume();
      } else {
        await _player.play(_source);
        _started = true;
        await _player.setPlaybackRate(state.speed);
      }
      emit(state.copyWith(isPlaying: true));
    } catch (_) {
      _started = false;
      emit(state.copyWith(isPlaying: false, isLoading: false, hasError: true));
    }
  }

  /// While a finger drags the slider, the time follows it and nothing is
  /// sought yet.
  void scrub(Duration to) {
    _scrubbing = true;
    emit(state.copyWith(position: to));
  }

  Future<void> seek(Duration to) async {
    final max = state.duration;
    final target = to < Duration.zero
        ? Duration.zero
        : (max > Duration.zero && to > max ? max : to);
    emit(state.copyWith(position: target));
    try {
      if (_started) await _player.seek(target);
    } catch (_) {}
    _scrubbing = false;
  }

  Future<void> skip(Duration by) => seek(state.position + by);

  /// 1x, then 1.5x, then 2x, then back to 1x.
  Future<void> cycleSpeed() async {
    final next = speeds[(speeds.indexOf(state.speed) + 1) % speeds.length];
    emit(state.copyWith(speed: next));
    try {
      if (_started) await _player.setPlaybackRate(next);
    } catch (_) {}
  }

  @override
  Future<void> close() async {
    for (final s in _subs) {
      await s.cancel();
    }
    await _player.dispose();
    return super.close();
  }
}
