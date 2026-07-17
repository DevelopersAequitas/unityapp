import 'package:equatable/equatable.dart';

import 'package:unity/features/voice_input/presentation/bloc/voice_input_state.dart';

abstract class VoiceInputEvent extends Equatable {
  const VoiceInputEvent();

  @override
  List<Object?> get props => [];
}

class StartRecordingEvent extends VoiceInputEvent {
  final String fieldId;
  final String originalText;
  final VoiceInputMode mode;

  const StartRecordingEvent({
    required this.fieldId,
    required this.originalText,
    required this.mode,
  });

  @override
  List<Object?> get props => [fieldId, originalText, mode];
}

class StopRecordingEvent extends VoiceInputEvent {}

class CancelRecordingEvent extends VoiceInputEvent {}

class PauseRecordingEvent extends VoiceInputEvent {}

class ResumeRecordingEvent extends VoiceInputEvent {}

class RestartRecordingEvent extends VoiceInputEvent {}

class DurationTickEvent extends VoiceInputEvent {
  final int duration;
  const DurationTickEvent(this.duration);

  @override
  List<Object?> get props => [duration];
}

class SpeechResultEvent extends VoiceInputEvent {
  final String recognizedWords;
  const SpeechResultEvent(this.recognizedWords);

  @override
  List<Object?> get props => [recognizedWords];
}

class SpeechTimeoutEvent extends VoiceInputEvent {}

class ErrorOccurredEvent extends VoiceInputEvent {
  final String error;
  const ErrorOccurredEvent(this.error);

  @override
  List<Object?> get props => [error];
}
