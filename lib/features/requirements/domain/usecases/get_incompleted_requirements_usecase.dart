import '../entities/requirement.dart';
import '../repositories/requirement_repository.dart';

class GetIncompletedRequirementsUseCase {
  final RequirementRepository repository;

  GetIncompletedRequirementsUseCase(this.repository);

  Future<List<Requirement>> execute() {
    return repository.getIncompletedRequirements();
  }
}
