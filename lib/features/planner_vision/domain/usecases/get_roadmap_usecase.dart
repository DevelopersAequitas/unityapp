import '../entities/roadmap_entities.dart';
import '../repositories/planner_vision_repository.dart';

class GetRoadmapUseCase {
  final PlannerVisionRepository repository;

  const GetRoadmapUseCase(this.repository);

  Future<RoadmapEntity> call() => repository.getRoadmap();
}
