import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class GetVisionOverviewUseCase {
  final PlannerVisionRepository repository;

  const GetVisionOverviewUseCase(this.repository);

  Future<VisionOverviewEntity> call() => repository.getOverview();
}
