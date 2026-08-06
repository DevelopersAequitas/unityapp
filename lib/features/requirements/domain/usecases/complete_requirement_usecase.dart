import '../repositories/requirement_repository.dart';

class CompleteRequirementUseCase {
  final RequirementRepository repository;

  CompleteRequirementUseCase(this.repository);

  Future<void> execute(String id, {String? subject}) {
    return repository.completeRequirement(id, subject: subject);
  }
}
