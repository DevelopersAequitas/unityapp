import '../entities/mentor_submission.dart';
import '../repositories/mentor_repository.dart';

class GetMentorSubmissionsUseCase {
  final MentorRepository repository;

  const GetMentorSubmissionsUseCase(this.repository);

  Future<List<MentorSubmission>> call() {
    return repository.getSubmissions();
  }
}
