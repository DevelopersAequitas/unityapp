import '../entities/requirement.dart';

abstract class RequirementRepository {
  Future<List<Requirement>> getIncompletedRequirements();
  Future<List<Requirement>> getMyRequirements();
  Future<void> completeRequirement(String id);
  Future<void> fulfillRequirement(String id, String message);
  Future<void> createRequirement({
    required String subject,
    required String description,
    required String category,
    required String regionLabel,
    required String cityName,
    required String? mediaId,
  });
  Future<Requirement> getRequirementById(String id);
}
