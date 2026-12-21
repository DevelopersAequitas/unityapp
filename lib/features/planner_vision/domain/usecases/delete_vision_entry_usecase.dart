import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class DeleteVisionEntryUseCase {
  final PlannerVisionRepository repository;

  const DeleteVisionEntryUseCase(this.repository);

  Future<void> call(VisionEntryKind kind, String id) =>
      repository.deleteEntry(kind, id);
}
