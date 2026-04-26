import '../entities/requirement.dart';
import '../repositories/requirement_repository.dart';

class GetMyRequirementsUseCase {
  final RequirementRepository repository;

  GetMyRequirementsUseCase(this.repository);

  Future<List<Requirement>> call() async {
    return await repository.getMyRequirements();
  }
}
