abstract class PermissionService {
  /// Request microphone record audio permission
  Future<bool> requestMicrophonePermission();

  /// Request system speech recognition permission
  Future<bool> requestSpeechRecognitionPermission();

  /// Check if microphone permission is granted
  Future<bool> hasMicrophonePermission();

  /// Check if speech recognition permission is granted
  Future<bool> hasSpeechRecognitionPermission();

  /// Check if microphone permission is permanently denied (requiring settings redirect)
  Future<bool> isMicrophonePermanentlyDenied();

  /// Check if speech recognition permission is permanently denied (requiring settings redirect)
  Future<bool> isSpeechRecognitionPermanentlyDenied();

  /// Open application system settings
  Future<void> openSettings();
}
