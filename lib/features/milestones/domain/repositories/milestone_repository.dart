import '../entities/milestone_entity.dart';

abstract class MilestoneRepository {
  Future<LatestMilestoneEntity> getLatestMilestone(String userId);
  Future<List<MilestoneItemEntity>> getMilestoneHistory(String userId);
}
