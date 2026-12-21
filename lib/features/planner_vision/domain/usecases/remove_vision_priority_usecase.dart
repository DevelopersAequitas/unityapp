import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class RemoveVisionPriorityUseCase {
  final PlannerVisionRepository repository;

  const RemoveVisionPriorityUseCase(this.repository);

  Future<VisionBoardEntity> call(String priorityId) =>
      repository.removePriority(priorityId);
}
