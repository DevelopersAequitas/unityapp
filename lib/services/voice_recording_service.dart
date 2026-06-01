import 'dart:io';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:permission_handler/permission_handler.dart';

/// Voice recording service - handles recording, pausing, stopping audio
class VoiceRecordingService {
  late final AudioRecorder _recorder;
  String? _recordingPath;
  bool _isRecording = false;

  VoiceRecordingService() {
    _recorder = AudioRecorder();
  }

  bool get isRecording => _isRecording;
  String? get recordingPath => _recordingPath;

  /// Request recording permission
  Future<bool> requestPermission() async {
    try {
      final status = await Permission.microphone.request();
      return status.isGranted || status.isDenied;
    } catch (e) {
      debugPrint('Error requesting microphone permission: $e');
      return false;
    }
  }

  /// Start recording voice note
  /// Returns the path where the recording will be saved
  Future<String?> startRecording() async {
    try {
      // Check if already recording
      if (_isRecording) {
        return _recordingPath;
      }

      // Request permission if needed
      final hasPermission = await requestPermission();
      if (!hasPermission) {
        throw Exception('Recording permission denied');
      }

      // Generate unique filename with timestamp
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final tempDir = Directory.systemTemp;
      _recordingPath = '${tempDir.path}/voice_note_$timestamp.m4a';

      // Start recording to file
      await _recorder.start(
        RecordConfig(
          encoder: AudioEncoder.aacLc,
          bitRate: 128000,
          sampleRate: 44100,
          numChannels: 1,
        ),
        path: _recordingPath!,
      );

      _isRecording = true;
      return _recordingPath;
    } catch (e) {
      debugPrint('Error starting recording: $e');
      _isRecording = false;
      _recordingPath = null;
      rethrow;
    }
  }

  /// Stop recording and return the file
  /// Returns the File if successful, null otherwise
  Future<File?> stopRecording() async {
    try {
      if (!_isRecording || _recordingPath == null) {
        return null;
      }

      final path = await _recorder.stop();
      _isRecording = false;

      if (path != null && await File(path).exists()) {
        return File(path);
      }
      return null;
    } catch (e) {
      debugPrint('Error stopping recording: $e');
      _isRecording = false;
      rethrow;
    }
  }

  /// Cancel recording and delete the file
  Future<void> cancelRecording() async {
    try {
      if (_recordingPath != null && await File(_recordingPath!).exists()) {
        await File(_recordingPath!).delete();
      }
    } catch (e) {
      debugPrint('Error canceling recording: $e');
    } finally {
      await _recorder.stop();
      _isRecording = false;
      _recordingPath = null;
    }
  }

  /// Check recording duration in seconds
  /// This is a helper to show duration during recording
  Future<int> getRecordingDuration() async {
    try {
      if (!_isRecording || _recordingPath == null) {
        return 0;
      }

      final file = File(_recordingPath!);
      if (await file.exists()) {
        final stat = await file.stat();
        // Rough estimate: 1 second of audio is ~4KB in m4a format
        return (stat.size ~/ 4000).clamp(0, 3600);
      }
      return 0;
    } catch (e) {
      return 0;
    }
  }

  /// Dispose resources
  Future<void> dispose() async {
    try {
      await _recorder.dispose();
    } catch (e) {
      debugPrint('Error disposing recorder: $e');
    }
  }
}
