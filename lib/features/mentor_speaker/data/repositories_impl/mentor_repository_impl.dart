import '../../domain/entities/mentor_submission.dart';
import '../../domain/repositories/mentor_repository.dart';
import '../datasources/mentor_remote_data_source.dart';
import '../models/mentor_submission_model.dart';

class MentorRepositoryImpl implements MentorRepository {
  final MentorRemoteDataSource remoteDataSource;

  const MentorRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<MentorSubmission>> getSubmissions() async {
    return await remoteDataSource.getSubmissions();
  }

  @override
  Future<Map<String, dynamic>> submitApplication(MentorSubmission submission) async {
    final model = MentorSubmissionModel(
      firstName: submission.firstName,
      lastName: submission.lastName,
      email: submission.email,
      phone: submission.phone,
      city: submission.city,
      linkedinProfile: submission.linkedinProfile,
    );
    return await remoteDataSource.submitApplication(model);
  }
}
