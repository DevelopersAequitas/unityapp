import '../repositories/planner_milestones_repository.dart';

class UploadMilestoneEvidenceUseCase {
  final PlannerMilestonesRepository repository;

  const UploadMilestoneEvidenceUseCase(this.repository);

  Future<String> call(String filePath) => repository.uploadEvidence(filePath);
}
