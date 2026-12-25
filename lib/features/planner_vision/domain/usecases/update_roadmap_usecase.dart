import '../entities/roadmap_entities.dart';
import '../repositories/planner_vision_repository.dart';

class UpdateRoadmapUseCase {
  final PlannerVisionRepository repository;

  const UpdateRoadmapUseCase(this.repository);

  Future<RoadmapEntity> call(RoadmapChange change) =>
      repository.updateRoadmap(change);
}
