import 'package:permission_handler/permission_handler.dart';
import 'package:unity/features/voice_input/domain/services/permission_service.dart';

class PermissionServiceImpl implements PermissionService {
  @override
  Future<bool> requestMicrophonePermission() async {
    final status = await Permission.microphone.request();
    return status.isGranted;
  }

  @override
  Future<bool> requestSpeechRecognitionPermission() async {
    final status = await Permission.speech.request();
    return status.isGranted;
  }

  @override
  Future<bool> hasMicrophonePermission() async {
    return await Permission.microphone.isGranted;
  }

  @override
  Future<bool> hasSpeechRecognitionPermission() async {
    return await Permission.speech.isGranted;
  }

  @override
  Future<bool> isMicrophonePermanentlyDenied() async {
    return await Permission.microphone.isPermanentlyDenied;
  }

  @override
  Future<bool> isSpeechRecognitionPermanentlyDenied() async {
    return await Permission.speech.isPermanentlyDenied;
  }

  @override
  Future<void> openSettings() async {
    await openAppSettings();
  }
}
