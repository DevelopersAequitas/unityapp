import 'package:unity/features/highlights/domain/entities/certification_question_entity.dart';
import 'package:unity/features/highlights/domain/repositories/entrepreneur_certification_repository.dart';

class GetEntrepreneurCertificationQuestionsUseCase {
  final EntrepreneurCertificationRepository repository;

  GetEntrepreneurCertificationQuestionsUseCase(this.repository);

  Future<List<CertificationQuestionEntity>> call() async {
    return await repository.getQuestions();
  }
}
