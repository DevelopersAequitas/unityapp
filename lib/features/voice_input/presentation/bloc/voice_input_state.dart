import 'package:equatable/equatable.dart';

enum VoiceInputStatus {
  initial,
  requestingPermission,
  permissionDenied,
  recording,
  paused,
  stopping,
  success,
  failure,
  restarting,
}

enum VoiceInputMode {
  chatGPT, // Prioritizes audio recording, optimized for long sessions (10+ min)
  gemini,  // Prioritizes live, real-time speech dictation
}

class VoiceInputState extends Equatable {
  final VoiceInputStatus status;
  final VoiceInputMode mode;
  final String? activeFieldId;
  final String originalText;
  final String liveTranscription;
  final String accumulatedTranscription;
  final int durationSeconds;
  final String? audioPath;
  final String? errorMessage;
  final bool isPermanentlyDenied;

  const VoiceInputState({
    this.status = VoiceInputStatus.initial,
    this.mode = VoiceInputMode.chatGPT,
    this.activeFieldId,
    this.originalText = '',
    this.liveTranscription = '',
    this.accumulatedTranscription = '',
    this.durationSeconds = 0,
    this.audioPath,
    this.errorMessage,
    this.isPermanentlyDenied = false,
  });

  /// The combined, final transcription of both current active session and
  /// previous sessions before any automatic silence-timeout restarts.
  String get fullTranscription {
    if (accumulatedTranscription.isEmpty) return liveTranscription;
    if (liveTranscription.isEmpty) return accumulatedTranscription;
    return '$accumulatedTranscription $liveTranscription';
  }

  VoiceInputState copyWith({
    VoiceInputStatus? status,
    VoiceInputMode? mode,
    String? activeFieldId,
    String? originalText,
    String? liveTranscription,
    String? accumulatedTranscription,
    int? durationSeconds,
    String? audioPath,
    String? errorMessage,
    bool? isPermanentlyDenied,
  }) {
    return VoiceInputState(
      status: status ?? this.status,
      mode: mode ?? this.mode,
      activeFieldId: activeFieldId ?? this.activeFieldId,
      originalText: originalText ?? this.originalText,
      liveTranscription: liveTranscription ?? this.liveTranscription,
      accumulatedTranscription:
          accumulatedTranscription ?? this.accumulatedTranscription,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      audioPath: audioPath ?? this.audioPath,
      errorMessage: errorMessage ?? this.errorMessage,
      isPermanentlyDenied: isPermanentlyDenied ?? this.isPermanentlyDenied,
    );
  }

  @override
  List<Object?> get props => [
        status,
        mode,
        activeFieldId,
        originalText,
        liveTranscription,
        accumulatedTranscription,
        durationSeconds,
        audioPath,
        errorMessage,
        isPermanentlyDenied,
      ];
}
