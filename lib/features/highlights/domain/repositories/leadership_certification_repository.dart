import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/entities/leadership_certification_result_entity.dart';

abstract class LeadershipCertificationRepository {
  Future<List<CertificationQuestionEntity>> getQuestions();
  Future<LeadershipCertificationResultEntity> submitCertification({
    required String fullName,
    required String businessName,
    required String email,
    required String contactNo,
    required Map<String, String> answers,
  });
}
