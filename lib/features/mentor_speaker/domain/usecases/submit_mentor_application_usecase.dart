import '../entities/mentor_submission.dart';
import '../repositories/mentor_repository.dart';

class SubmitMentorApplicationUseCase {
  final MentorRepository repository;

  const SubmitMentorApplicationUseCase(this.repository);

  Future<Map<String, dynamic>> call(MentorSubmission submission) {
    return repository.submitApplication(submission);
  }
}
