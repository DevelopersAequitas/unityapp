import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'recorded_voice.dart';
import 'voice_recording_service.dart';

enum VoiceRecorderStatus { idle, recording, paused, denied, failure }

class VoiceRecorderState extends Equatable {
  final VoiceRecorderStatus status;
  final int seconds;

  /// The most recent loudness readings, oldest first, for the live bars.
  final List<double> levels;

  const VoiceRecorderState({
    this.status = VoiceRecorderStatus.idle,
    this.seconds = 0,
    this.levels = const [],
  });

  bool get isRecording => status == VoiceRecorderStatus.recording;

  bool get isPaused => status == VoiceRecorderStatus.paused;

  /// A clip is being made, whether or not it is paused right now.
  bool get isActive => isRecording || isPaused;

  @override
  List<Object?> get props => [status, seconds, levels];
}

/// Drives a record, stop or cancel flow. Reusable anywhere a screen needs a
/// voice clip: notes, tasks, chat and so on.
class VoiceRecorderCubit extends Cubit<VoiceRecorderState> {
  /// The limit for a short voice note: it stops by itself after ten minutes.
  static const defaultMaxSeconds = 600;

  /// How many bars the live level display keeps.
  static const levelCount = 32;

  final VoiceRecordingService _service;

  /// The recording stops by itself after this many seconds. Null means no
  /// limit, for a meeting that lasts as long as it lasts.
  final int? maxSeconds;

  /// A long recording is cut into parts of this many seconds, each handed to
  /// [onSegment] as it is finished, so a long meeting is never one fragile
  /// file. Recording carries on into the next part without a pause the member
  /// would notice. Null keeps one clip.
  final int? segmentSeconds;
  final ValueChanged<RecordedVoice>? onSegment;

  /// Gets the clip when the limit stops the recording by itself.
  final ValueChanged<RecordedVoice>? onAutoStopped;

  Timer? _timer;
  StreamSubscription<double>? _levels;
  bool _rolling = false;

  VoiceRecorderCubit(
    this._service, {
    this.maxSeconds = defaultMaxSeconds,
    this.segmentSeconds,
    this.onSegment,
    this.onAutoStopped,
  }) : super(const VoiceRecorderState());

  Future<void> start() async {
    if (state.isActive) return;
    try {
      final granted = await _service.start();
      if (!granted) {
        emit(const VoiceRecorderState(status: VoiceRecorderStatus.denied));
        return;
      }
      emit(const VoiceRecorderState(status: VoiceRecorderStatus.recording));
      _timer = Timer.periodic(const Duration(seconds: 1), _tick);
      _levels = _service.levels().listen(_onLevel);
    } catch (_) {
      emit(const VoiceRecorderState(status: VoiceRecorderStatus.failure));
    }
  }

  void _onLevel(double level) {
    if (!state.isRecording) return;
    final next = [...state.levels, level];
    emit(
      VoiceRecorderState(
        status: VoiceRecorderStatus.recording,
        seconds: state.seconds,
        levels: next.length > levelCount
            ? next.sublist(next.length - levelCount)
            : next,
      ),
    );
  }

  void _tick(Timer t) {
    emit(
      VoiceRecorderState(
        status: VoiceRecorderStatus.recording,
        seconds: state.seconds + 1,
        levels: state.levels,
      ),
    );
    final limit = maxSeconds;
    if (limit != null && state.seconds >= limit) {
      stop().then((v) {
        if (v != null) onAutoStopped?.call(v);
      });
      return;
    }
    final part = segmentSeconds;
    if (part != null && state.seconds % part == 0) _roll();
  }

  /// Closes the part so far and starts the next one straight away.
  Future<void> _roll() async {
    if (_rolling) return;
    _rolling = true;
    try {
      await _levels?.cancel();
      final voice = await _service.stop();
      if (voice != null) onSegment?.call(voice);
      if (isClosed) return;
      await _service.start();
      _levels = _service.levels().listen(_onLevel);
    } catch (_) {
      _timer?.cancel();
      if (!isClosed) {
        emit(const VoiceRecorderState(status: VoiceRecorderStatus.failure));
      }
    } finally {
      _rolling = false;
    }
  }

  /// The finished clip, or null when it was too short or failed.
  Future<RecordedVoice?> stop() async {
    if (!state.isActive) return null;
    // Let a part that is being closed finish first.
    while (_rolling) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
    _timer?.cancel();
    await _levels?.cancel();
    try {
      final voice = await _service.stop();
      emit(
        VoiceRecorderState(
          status: voice == null
              ? VoiceRecorderStatus.failure
              : VoiceRecorderStatus.idle,
        ),
      );
      return voice;
    } catch (_) {
      emit(const VoiceRecorderState(status: VoiceRecorderStatus.failure));
      return null;
    }
  }

  Future<void> pause() async {
    if (!state.isRecording) return;
    _timer?.cancel();
    try {
      await _service.pause();
      emit(
        VoiceRecorderState(
          status: VoiceRecorderStatus.paused,
          seconds: state.seconds,
          levels: state.levels,
        ),
      );
    } catch (_) {
      emit(const VoiceRecorderState(status: VoiceRecorderStatus.failure));
    }
  }

  Future<void> resume() async {
    if (!state.isPaused) return;
    try {
      await _service.resume();
      emit(
        VoiceRecorderState(
          status: VoiceRecorderStatus.recording,
          seconds: state.seconds,
          levels: state.levels,
        ),
      );
      _timer = Timer.periodic(const Duration(seconds: 1), _tick);
    } catch (_) {
      emit(const VoiceRecorderState(status: VoiceRecorderStatus.failure));
    }
  }

  Future<void> cancel() async {
    _timer?.cancel();
    await _levels?.cancel();
    await _service.cancel();
    emit(const VoiceRecorderState());
  }

  @override
  Future<void> close() async {
    _timer?.cancel();
    await _levels?.cancel();
    await _service.dispose();
    return super.close();
  }
}
