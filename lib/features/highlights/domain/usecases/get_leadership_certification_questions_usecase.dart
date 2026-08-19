import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/repositories/leadership_certification_repository.dart';

class GetLeadershipCertificationQuestionsUseCase {
  final LeadershipCertificationRepository repository;

  GetLeadershipCertificationQuestionsUseCase(this.repository);

  Future<List<CertificationQuestionEntity>> call() async {
    return await repository.getQuestions();
  }
}
