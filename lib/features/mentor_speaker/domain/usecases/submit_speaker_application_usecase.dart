import 'dart:io';
import '../entities/speaker_submission.dart';
import '../repositories/speaker_repository.dart';

class SubmitSpeakerApplicationUseCase {
  final SpeakerRepository repository;

  const SubmitSpeakerApplicationUseCase(this.repository);

  Future<Map<String, dynamic>> call({
    required SpeakerSubmission submission,
    File? imageFile,
  }) {
    return repository.submitApplication(
      submission: submission,
      imageFile: imageFile,
    );
  }
}
