import '../entities/requirement.dart';
import '../repositories/requirement_repository.dart';

class GetRequirementByIdUseCase {
  final RequirementRepository repository;

  GetRequirementByIdUseCase(this.repository);

  Future<Requirement> execute(String id) {
    return repository.getRequirementById(id);
  }
}
