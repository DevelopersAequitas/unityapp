import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class CreateNextActionTaskUseCase {
  final PlannerVisionRepository repository;

  const CreateNextActionTaskUseCase(this.repository);

  Future<VisionPriorityEntity> call(
    String priorityId, {
    required bool addToToday,
  }) => repository.createNextActionTask(priorityId, addToToday: addToToday);
}
