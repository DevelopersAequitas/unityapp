import 'dart:io';
import '../../domain/entities/speaker_submission.dart';
import '../../domain/repositories/speaker_repository.dart';
import '../datasources/speaker_remote_data_source.dart';
import '../models/speaker_submission_model.dart';

class SpeakerRepositoryImpl implements SpeakerRepository {
  final SpeakerRemoteDataSource remoteDataSource;

  const SpeakerRepositoryImpl(this.remoteDataSource);

  @override
  Future<List<SpeakerSubmission>> getSubmissions() async {
    return await remoteDataSource.getSubmissions();
  }

  @override
  Future<Map<String, dynamic>> submitApplication({
    required SpeakerSubmission submission,
    File? imageFile,
  }) async {
    final model = SpeakerSubmissionModel(
      firstName: submission.firstName,
      lastName: submission.lastName,
      email: submission.email,
      phone: submission.phone,
      city: submission.city,
      company: submission.company,
      designation: submission.designation,
      topicExpertise: submission.topicExpertise,
      linkedinProfile: submission.linkedinProfile,
      briefBio: submission.briefBio,
    );
    return await remoteDataSource.submitApplication(
      model: model,
      imageFile: imageFile,
    );
  }
}
