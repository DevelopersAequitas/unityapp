import '../entities/speaker_submission.dart';
import '../repositories/speaker_repository.dart';

class GetSpeakerSubmissionsUseCase {
  final SpeakerRepository repository;

  const GetSpeakerSubmissionsUseCase(this.repository);

  Future<List<SpeakerSubmission>> call() {
    return repository.getSubmissions();
  }
}
