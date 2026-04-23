import '../repositories/requirement_repository.dart';

class FulfillRequirementUseCase {
  final RequirementRepository repository;

  FulfillRequirementUseCase(this.repository);

  Future<void> execute(String id, String message) {
    return repository.fulfillRequirement(id, message);
  }
}
