import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'recorded_voice.dart';

/// Records one voice clip at a time. Kept behind an interface so screens and
/// tests never touch the microphone directly.
abstract class VoiceRecordingService {
  /// Returns false when microphone access is not granted.
  Future<bool> start();

  Future<void> pause();

  Future<void> resume();

  /// Stops and returns the clip, or null when nothing usable was recorded.
  Future<RecordedVoice?> stop();

  /// Stops and deletes the clip.
  Future<void> cancel();

  /// Loudness of the voice while recording, 0 (silent) to 1 (loud).
  Stream<double> levels();

  Future<void> dispose();
}

class RecordVoiceService implements VoiceRecordingService {
  /// Where clips are written. Leave null for a temporary folder, which the
  /// system may clear. A draft gives a folder that stays.
  final Future<String> Function()? folder;

  RecordVoiceService({this.folder});

  final AudioRecorder _recorder = AudioRecorder();
  final Stopwatch _clock = Stopwatch();
  String? _path;

  @override
  Future<bool> start() async {
    if (!await _recorder.hasPermission()) return false;
    final dir = folder != null
        ? await folder!()
        : (await getTemporaryDirectory()).path;
    final path = '$dir/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(
      // Speech needs far less than music: mono, 16 kHz, 32 kbps is about
      // 240 KB a minute, an eighth of the 44.1 kHz stereo default.
      RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 32000,
        sampleRate: 16000,
        numChannels: 1,
      ),
      path: path,
    );
    _path = path;
    _clock
      ..reset()
      ..start();
    return true;
  }

  @override
  Future<void> pause() async {
    await _recorder.pause();
    _clock.stop();
  }

  @override
  Future<void> resume() async {
    await _recorder.resume();
    _clock.start();
  }

  @override
  Future<RecordedVoice?> stop() async {
    _clock.stop();
    final stopped = await _recorder.stop();
    final path = stopped ?? _path;
    _path = null;
    final seconds = _clock.elapsed.inSeconds;
    if (path == null || seconds < 1 || !File(path).existsSync()) {
      await _delete(path);
      return null;
    }
    return RecordedVoice(path: path, seconds: seconds);
  }

  @override
  Future<void> cancel() async {
    _clock.stop();
    String? path;
    try {
      path = await _recorder.stop() ?? _path;
    } catch (_) {
      path = _path;
    }
    _path = null;
    await _delete(path);
  }

  Future<void> _delete(String? path) async {
    if (path == null) return;
    try {
      final f = File(path);
      if (f.existsSync()) await f.delete();
    } catch (_) {}
  }

  @override
  Stream<double> levels() => _recorder
      .onAmplitudeChanged(const Duration(milliseconds: 100))
      .map((a) => ((a.current + 50) / 50).clamp(0.0, 1.0));

  @override
  Future<void> dispose() => _recorder.dispose();
}
