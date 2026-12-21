import '../../features/planner_milestones/data/datasources/planner_milestones_remote_datasource.dart';
import '../../features/planner_milestones/data/repositories_impl/planner_milestones_repository_impl.dart';
import '../../features/planner_milestones/domain/usecases/get_planner_milestones_usecase.dart';
import '../../features/planner_milestones/domain/usecases/create_planner_milestone_usecase.dart';
import '../../features/planner_milestones/domain/usecases/update_planner_milestone_usecase.dart';
import '../../features/planner_milestones/domain/usecases/delete_planner_milestone_usecase.dart';
import '../../features/planner_milestones/domain/usecases/add_milestone_task_usecase.dart';
import '../../features/planner_milestones/domain/usecases/achieve_planner_milestone_usecase.dart';
import '../../features/planner_milestones/domain/usecases/reschedule_planner_milestone_usecase.dart';
import '../../features/planner_milestones/domain/usecases/upload_milestone_evidence_usecase.dart';
import '../network/dio_client.dart';

class PlannerMilestonesDependencies {
  final GetPlannerMilestonesUseCase getMilestones;
  final CreatePlannerMilestoneUseCase createMilestone;
  final UpdatePlannerMilestoneUseCase updateMilestone;
  final DeletePlannerMilestoneUseCase deleteMilestone;
  final AddMilestoneTaskUseCase addTask;
  final AchievePlannerMilestoneUseCase achieve;
  final ReschedulePlannerMilestoneUseCase reschedule;
  final UploadMilestoneEvidenceUseCase uploadEvidence;

  const PlannerMilestonesDependencies._({
    required this.getMilestones,
    required this.createMilestone,
    required this.updateMilestone,
    required this.deleteMilestone,
    required this.addTask,
    required this.achieve,
    required this.reschedule,
    required this.uploadEvidence,
  });

  factory PlannerMilestonesDependencies.create(DioClient dioClient) {
    final repository = PlannerMilestonesRepositoryImpl(
      remote: PlannerMilestonesRemoteDataSourceImpl(dioClient: dioClient),
    );
    return PlannerMilestonesDependencies._(
      getMilestones: GetPlannerMilestonesUseCase(repository),
      createMilestone: CreatePlannerMilestoneUseCase(repository),
      updateMilestone: UpdatePlannerMilestoneUseCase(repository),
      deleteMilestone: DeletePlannerMilestoneUseCase(repository),
      addTask: AddMilestoneTaskUseCase(repository),
      achieve: AchievePlannerMilestoneUseCase(repository),
      reschedule: ReschedulePlannerMilestoneUseCase(repository),
      uploadEvidence: UploadMilestoneEvidenceUseCase(repository),
    );
  }
}
