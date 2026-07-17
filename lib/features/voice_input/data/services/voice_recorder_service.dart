import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

abstract class VoiceRecorderService {
  Future<String?> startRecording({required String fieldId});
  Future<String?> stopRecording();
  Future<void> cancelRecording();
  Future<void> pauseRecording();
  Future<void> resumeRecording();
  bool get isRecording;
  bool get isPaused;
  Future<void> dispose();
}

class VoiceRecorderServiceImpl implements VoiceRecorderService {
  final AudioRecorder _audioRecorder = AudioRecorder();
  bool _isRecording = false;
  bool _isPaused = false;
  String? _filePath;

  @override
  bool get isRecording => _isRecording;

  @override
  bool get isPaused => _isPaused;

  @override
  Future<String?> startRecording({required String fieldId}) async {
    if (_isRecording) return _filePath;

    try {
      final appDocDir = await getApplicationDocumentsDirectory();
      final voiceDir = Directory('${appDocDir.path}/voice_inputs');
      if (!await voiceDir.exists()) {
        await voiceDir.create(recursive: true);
      }

      final timestamp = DateTime.now().millisecondsSinceEpoch;
      _filePath = '${voiceDir.path}/voice_${fieldId}_$timestamp.m4a';

      await _audioRecorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: 44100,
          bitRate: 128000,
          numChannels: 1,
        ),
        path: _filePath!,
      );

      _isRecording = true;
      _isPaused = false;
      return _filePath;
    } catch (e) {
      debugPrint('Error starting voice recorder: $e');
      _isRecording = false;
      _filePath = null;
      rethrow;
    }
  }

  @override
  Future<String?> stopRecording() async {
    if (!_isRecording) return null;
    try {
      final path = await _audioRecorder.stop();
      _isRecording = false;
      _isPaused = false;
      return path;
    } catch (e) {
      debugPrint('Error stopping voice recorder: $e');
      _isRecording = false;
      _isPaused = false;
      rethrow;
    }
  }

  @override
  Future<void> cancelRecording() async {
    try {
      await _audioRecorder.stop();
      if (_filePath != null) {
        final file = File(_filePath!);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (e) {
      debugPrint('Error canceling voice recording: $e');
    } finally {
      _isRecording = false;
      _isPaused = false;
      _filePath = null;
    }
  }

  @override
  Future<void> pauseRecording() async {
    if (!_isRecording || _isPaused) return;
    try {
      await _audioRecorder.pause();
      _isPaused = true;
    } catch (e) {
      debugPrint('Error pausing recording: $e');
    }
  }

  @override
  Future<void> resumeRecording() async {
    if (!_isRecording || !_isPaused) return;
    try {
      await _audioRecorder.resume();
      _isPaused = false;
    } catch (e) {
      debugPrint('Error resuming recording: $e');
    }
  }

  @override
  Future<void> dispose() async {
    try {
      await _audioRecorder.dispose();
    } catch (e) {
      debugPrint('Error disposing AudioRecorder: $e');
    }
  }
}
