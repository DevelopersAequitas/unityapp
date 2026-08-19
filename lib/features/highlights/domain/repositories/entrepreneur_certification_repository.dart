import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/entities/entrepreneur_certification_result_entity.dart';

abstract class EntrepreneurCertificationRepository {
  Future<List<CertificationQuestionEntity>> getQuestions();
  Future<EntrepreneurCertificationResultEntity> submitCertification({
    required String fullName,
    required String businessName,
    required String email,
    required String contactNo,
    required Map<String, String> answers,
  });
}
