import '../../features/planner_vision/data/datasources/planner_vision_remote_datasource.dart';
import '../../features/planner_vision/data/repositories_impl/planner_vision_repository_impl.dart';
import '../../features/planner_vision/domain/usecases/get_roadmap_usecase.dart';
import '../../features/planner_vision/domain/usecases/update_roadmap_usecase.dart';
import '../../features/planner_vision/domain/usecases/get_vision_overview_usecase.dart';
import '../../features/planner_vision/domain/usecases/get_vision_entries_usecase.dart';
import '../../features/planner_vision/domain/usecases/save_vision_entry_usecase.dart';
import '../../features/planner_vision/domain/usecases/delete_vision_entry_usecase.dart';
import '../../features/planner_vision/domain/usecases/get_vision_board_usecase.dart';
import '../../features/planner_vision/domain/usecases/assign_vision_priority_usecase.dart';
import '../../features/planner_vision/domain/usecases/remove_vision_priority_usecase.dart';
import '../../features/planner_vision/domain/usecases/save_priority_section_usecase.dart';
import '../../features/planner_vision/domain/usecases/create_next_action_task_usecase.dart';
import '../network/dio_client.dart';

class PlannerVisionDependencies {
  final GetRoadmapUseCase getRoadmap;
  final UpdateRoadmapUseCase updateRoadmap;
  final GetVisionOverviewUseCase getOverview;
  final GetVisionEntriesUseCase getEntries;
  final SaveVisionEntryUseCase saveEntry;
  final DeleteVisionEntryUseCase deleteEntry;
  final GetVisionBoardUseCase getBoard;
  final AssignVisionPriorityUseCase assignPriority;
  final RemoveVisionPriorityUseCase removePriority;
  final SavePrioritySectionUseCase savePrioritySection;
  final CreateNextActionTaskUseCase createNextActionTask;

  const PlannerVisionDependencies._({
    required this.getRoadmap,
    required this.updateRoadmap,
    required this.getOverview,
    required this.getEntries,
    required this.saveEntry,
    required this.deleteEntry,
    required this.getBoard,
    required this.assignPriority,
    required this.removePriority,
    required this.savePrioritySection,
    required this.createNextActionTask,
  });

  factory PlannerVisionDependencies.create(DioClient dioClient) {
    final repository = PlannerVisionRepositoryImpl(
      remote: PlannerVisionRemoteDataSourceImpl(dioClient: dioClient),
    );
    return PlannerVisionDependencies._(
      getRoadmap: GetRoadmapUseCase(repository),
      updateRoadmap: UpdateRoadmapUseCase(repository),
      getOverview: GetVisionOverviewUseCase(repository),
      getEntries: GetVisionEntriesUseCase(repository),
      saveEntry: SaveVisionEntryUseCase(repository),
      deleteEntry: DeleteVisionEntryUseCase(repository),
      getBoard: GetVisionBoardUseCase(repository),
      assignPriority: AssignVisionPriorityUseCase(repository),
      removePriority: RemoveVisionPriorityUseCase(repository),
      savePrioritySection: SavePrioritySectionUseCase(repository),
      createNextActionTask: CreateNextActionTaskUseCase(repository),
    );
  }
}
