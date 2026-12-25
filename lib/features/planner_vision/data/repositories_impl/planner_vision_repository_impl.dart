import '../../domain/entities/roadmap_entities.dart';
import '../../domain/entities/vision_entities.dart';
import '../../domain/repositories/planner_vision_repository.dart';
import '../datasources/planner_vision_remote_datasource.dart';
import '../models/roadmap_model.dart';

class PlannerVisionRepositoryImpl implements PlannerVisionRepository {
  final PlannerVisionRemoteDataSource remote;

  const PlannerVisionRepositoryImpl({required this.remote});

  @override
  Future<RoadmapEntity> getRoadmap() async =>
      (await remote.getRoadmap()).toEntity();

  @override
  Future<RoadmapEntity> updateRoadmap(RoadmapChange change) async =>
      (await remote.updateRoadmap(RoadmapModel.change(change))).toEntity();

  @override
  Future<VisionOverviewEntity> getOverview() async =>
      (await remote.getOverview()).toEntity();

  @override
  Future<List<VisionEntryEntity>> getEntries(VisionEntryKind kind) async => [
    for (final m in await remote.getEntries(kind)) m.toEntity(kind),
  ];

  @override
  Future<VisionEntryEntity> saveEntry(
    VisionEntryKind kind,
    String? id,
    Map<String, String> fields,
  ) async => (await remote.saveEntry(kind, id, _clean(fields))).toEntity(kind);

  @override
  Future<void> deleteEntry(VisionEntryKind kind, String id) =>
      remote.deleteEntry(kind, id);

  @override
  Future<VisionBoardEntity> getBoard() async =>
      (await remote.getBoard()).toEntity();

  @override
  Future<VisionBoardEntity> assignPriority(
    String ideaId,
    int slot,
    String firstStep,
  ) async => (await remote.assignPriority({
    'idea_id': ideaId,
    'slot': slot,
    'first_step': firstStep.trim(),
  })).toEntity();

  @override
  Future<VisionBoardEntity> removePriority(String priorityId) async =>
      (await remote.removePriority(priorityId)).toEntity();

  @override
  Future<VisionPriorityEntity> savePrioritySection(
    String priorityId,
    String section,
    Map<String, String> fields,
  ) async => (await remote.savePrioritySection(
    priorityId,
    section,
    _clean(fields),
  )).toEntity();

  @override
  Future<VisionPriorityEntity> createNextActionTask(
    String priorityId, {
    required bool addToToday,
  }) async =>
      (await remote.createNextActionTask(priorityId, addToToday)).toEntity();

  Map<String, String> _clean(Map<String, String> fields) => {
    for (final e in fields.entries) e.key: e.value.trim(),
  };
}
