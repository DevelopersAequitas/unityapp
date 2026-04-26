import '../repositories/requirement_repository.dart';

class CreateRequirementUseCase {
  final RequirementRepository repository;

  CreateRequirementUseCase(this.repository);

  Future<void> execute({
    required String subject,
    required String description,
    required String category,
    required String regionLabel,
    required String cityName,
    required String? mediaId,
  }) async {
    return await repository.createRequirement(
      subject: subject,
      description: description,
      category: category,
      regionLabel: regionLabel,
      cityName: cityName,
      mediaId: mediaId,
    );
  }
}
