import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class SaveVisionEntryUseCase {
  final PlannerVisionRepository repository;

  const SaveVisionEntryUseCase(this.repository);

  Future<VisionEntryEntity> call(
    VisionEntryKind kind,
    String? id,
    Map<String, String> fields,
  ) => repository.saveEntry(kind, id, fields);
}
