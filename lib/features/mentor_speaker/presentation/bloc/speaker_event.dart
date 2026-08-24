import 'dart:io';
import '../../domain/entities/speaker_submission.dart';

abstract class SpeakerEvent {
  const SpeakerEvent();
}

class FetchSpeakerSubmissionsEvent extends SpeakerEvent {
  const FetchSpeakerSubmissionsEvent();
}

class SubmitSpeakerApplicationEvent extends SpeakerEvent {
  final SpeakerSubmission submission;
  final File? imageFile;

  const SubmitSpeakerApplicationEvent({
    required this.submission,
    this.imageFile,
  });
}

class ResetSpeakerFormEvent extends SpeakerEvent {
  const ResetSpeakerFormEvent();
}
