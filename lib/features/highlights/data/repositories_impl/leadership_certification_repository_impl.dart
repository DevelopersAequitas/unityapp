import 'package:unity/features/highlights/data/datasources/leadership_certification_remote_datasource.dart';
import 'package:unity/features/highlights/data/models/leadership_certification_submission_model.dart';
import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/entities/leadership_certification_result_entity.dart';
import 'package:unity/features/highlights/domain/repositories/leadership_certification_repository.dart';

class LeadershipCertificationRepositoryImpl
    implements LeadershipCertificationRepository {
  final LeadershipCertificationRemoteDataSource remoteDataSource;

  LeadershipCertificationRepositoryImpl({
    LeadershipCertificationRemoteDataSource? remoteDataSource,
  }) : remoteDataSource = remoteDataSource ??
            LeadershipCertificationRemoteDataSourceImpl();

  @override
  Future<List<CertificationQuestionEntity>> getQuestions() async {
    return await remoteDataSource.getQuestions();
  }

  @override
  Future<LeadershipCertificationResultEntity> submitCertification({
    required String fullName,
    required String businessName,
    required String email,
    required String contactNo,
    required Map<String, String> answers,
  }) async {
    final submission = LeadershipCertificationSubmissionModel(
      fullName: fullName,
      businessName: businessName,
      email: email,
      contactNo: contactNo,
      answers: answers,
    );
    return await remoteDataSource.submitCertification(submission);
  }
}
