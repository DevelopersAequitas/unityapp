import '../entities/mentor_submission.dart';

abstract class MentorRepository {
  Future<List<MentorSubmission>> getSubmissions();
  Future<Map<String, dynamic>> submitApplication(MentorSubmission submission);
}
