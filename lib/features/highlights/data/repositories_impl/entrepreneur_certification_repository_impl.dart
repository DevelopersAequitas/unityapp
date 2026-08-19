import 'package:unity/features/highlights/data/datasources/entrepreneur_certification_remote_datasource.dart';
import 'package:unity/features/highlights/data/models/entrepreneur_certification_submission_model.dart';
import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/entities/entrepreneur_certification_result_entity.dart';
import 'package:unity/features/highlights/domain/repositories/entrepreneur_certification_repository.dart';

class EntrepreneurCertificationRepositoryImpl
    implements EntrepreneurCertificationRepository {
  final EntrepreneurCertificationRemoteDataSource remoteDataSource;

  EntrepreneurCertificationRepositoryImpl({
    EntrepreneurCertificationRemoteDataSource? remoteDataSource,
  }) : remoteDataSource = remoteDataSource ??
            EntrepreneurCertificationRemoteDataSourceImpl();

  @override
  Future<List<CertificationQuestionEntity>> getQuestions() async {
    return await remoteDataSource.getQuestions();
  }

  @override
  Future<EntrepreneurCertificationResultEntity> submitCertification({
    required String fullName,
    required String businessName,
    required String email,
    required String contactNo,
    required Map<String, String> answers,
  }) async {
    final submission = EntrepreneurCertificationSubmissionModel(
      fullName: fullName,
      businessName: businessName,
      email: email,
      contactNo: contactNo,
      answers: answers,
    );
    return await remoteDataSource.submitCertification(submission);
  }
}
