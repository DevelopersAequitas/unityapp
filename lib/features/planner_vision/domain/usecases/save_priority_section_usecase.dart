import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class SavePrioritySectionUseCase {
  final PlannerVisionRepository repository;

  const SavePrioritySectionUseCase(this.repository);

  Future<VisionPriorityEntity> call(
    String priorityId,
    String section,
    Map<String, String> fields,
  ) => repository.savePrioritySection(priorityId, section, fields);
}
