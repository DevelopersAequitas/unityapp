import '../entities/vision_entities.dart';
import '../repositories/planner_vision_repository.dart';

class GetVisionEntriesUseCase {
  final PlannerVisionRepository repository;

  const GetVisionEntriesUseCase(this.repository);

  Future<List<VisionEntryEntity>> call(VisionEntryKind kind) =>
      repository.getEntries(kind);
}
