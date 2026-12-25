import '../entities/roadmap_entities.dart';
import '../entities/vision_entities.dart';

abstract class PlannerVisionRepository {
  Future<RoadmapEntity> getRoadmap();

  Future<RoadmapEntity> updateRoadmap(RoadmapChange change);

  Future<VisionOverviewEntity> getOverview();

  Future<List<VisionEntryEntity>> getEntries(VisionEntryKind kind);

  /// Creates when [id] is null, otherwise updates. The profile has one record.
  Future<VisionEntryEntity> saveEntry(
    VisionEntryKind kind,
    String? id,
    Map<String, String> fields,
  );

  Future<void> deleteEntry(VisionEntryKind kind, String id);

  Future<VisionBoardEntity> getBoard();

  /// Puts an idea in a priority slot, replacing the one there. The replaced
  /// idea stays on the board.
  Future<VisionBoardEntity> assignPriority(
    String ideaId,
    int slot,
    String firstStep,
  );

  Future<VisionBoardEntity> removePriority(String priorityId);

  Future<VisionPriorityEntity> savePrioritySection(
    String priorityId,
    String section,
    Map<String, String> fields,
  );

  /// Creates the linked task for the priority's next action.
  Future<VisionPriorityEntity> createNextActionTask(
    String priorityId, {
    required bool addToToday,
  });
}
