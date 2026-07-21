import '../entities/milestone_entity.dart';
import '../repositories/milestone_repository.dart';

class GetLatestMilestoneUseCase {
  final MilestoneRepository repository;

  GetLatestMilestoneUseCase(this.repository);

  Future<LatestMilestoneEntity> execute(String userId) {
    return repository.getLatestMilestone(userId);
  }
}
