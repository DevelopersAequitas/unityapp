import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class AssignVisionPriorityUseCase {
  final PlannerVisionRepository repository;

  const AssignVisionPriorityUseCase(this.repository);

  Future<VisionBoardEntity> call(String ideaId, int slot, String firstStep) =>
      repository.assignPriority(ideaId, slot, firstStep);
}
