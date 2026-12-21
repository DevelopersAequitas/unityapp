import '../../features/activity_planner/domain/entities/planner_link_option.dart';
import '../../features/activity_planner/data/datasources/planner_remote_datasource.dart';
import '../../features/activity_planner/data/repositories_impl/planner_repository_impl.dart';
import '../../features/activity_planner/domain/repositories/planner_repository.dart';
import '../../features/activity_planner/domain/usecases/create_planner_task_usecase.dart';
import '../../features/activity_planner/domain/usecases/delete_planner_task_usecase.dart';
import '../../features/activity_planner/domain/usecases/get_planner_tasks_usecase.dart';
import '../../features/activity_planner/domain/usecases/get_planner_templates_usecase.dart';
import '../../features/activity_planner/domain/usecases/get_planner_today_usecase.dart';
import '../../features/activity_planner/domain/usecases/update_planner_task_status_usecase.dart';
import '../../features/activity_planner/domain/usecases/reschedule_planner_task_usecase.dart';
import '../../features/activity_planner/domain/usecases/snooze_planner_task_usecase.dart';
import '../../features/activity_planner/domain/usecases/update_planner_task_usecase.dart';
import '../../features/activity_planner/domain/usecases/upload_planner_attachment_usecase.dart';
import '../../features/activity_planner/domain/entities/planner_task_page_entity.dart';
import '../../features/planner_goals/domain/entities/planner_goal_enums.dart';
import '../../features/planner_milestones/domain/entities/planner_milestone_page_entity.dart';
import '../../features/planner_notes/domain/entities/planner_note_page_entity.dart';
import '../cache/cache_store.dart';
import '../network/dio_client.dart';
import 'planner_calendar_dependencies.dart';
import 'planner_goals_dependencies.dart';
import 'planner_milestones_dependencies.dart';
import 'planner_notes_dependencies.dart';
import 'planner_vision_dependencies.dart';

/// Composition root for the Peers Activity planner feature. Kept out of
/// `AppDependencies` so that class only carries a single new field.
class PlannerDependencies {
  final PlannerRepository repository;
  final GetPlannerTodayUseCase getToday;
  final GetPlannerTasksUseCase getTasks;
  final GetPlannerTemplatesUseCase getTemplates;
  final CreatePlannerTaskUseCase createTask;
  final UpdatePlannerTaskUseCase updateTask;
  final UpdatePlannerTaskStatusUseCase updateTaskStatus;
  final DeletePlannerTaskUseCase deleteTask;
  final SnoozePlannerTaskUseCase snoozeTask;
  final ReschedulePlannerTaskUseCase rescheduleTask;
  final UploadPlannerAttachmentUseCase uploadAttachment;
  final PlannerNotesDependencies notes;
  final PlannerCalendarDependencies calendar;
  final PlannerMilestonesDependencies milestones;
  final PlannerGoalsDependencies goals;
  final PlannerVisionDependencies vision;

  const PlannerDependencies._({
    required this.repository,
    required this.getToday,
    required this.getTasks,
    required this.getTemplates,
    required this.createTask,
    required this.updateTask,
    required this.updateTaskStatus,
    required this.deleteTask,
    required this.snoozeTask,
    required this.rescheduleTask,
    required this.uploadAttachment,
    required this.notes,
    required this.calendar,
    required this.milestones,
    required this.goals,
    required this.vision,
  });

  factory PlannerDependencies.create(
    DioClient dioClient,
    CacheStore cacheStore,
  ) {
    final repository = PlannerRepositoryImpl(
      remoteDataSource: PlannerRemoteDataSourceImpl(dioClient: dioClient),
    );
    return PlannerDependencies._(
      repository: repository,
      getToday: GetPlannerTodayUseCase(repository),
      getTasks: GetPlannerTasksUseCase(repository),
      getTemplates: GetPlannerTemplatesUseCase(repository),
      createTask: CreatePlannerTaskUseCase(repository),
      updateTask: UpdatePlannerTaskUseCase(repository),
      updateTaskStatus: UpdatePlannerTaskStatusUseCase(repository),
      deleteTask: DeletePlannerTaskUseCase(repository),
      snoozeTask: SnoozePlannerTaskUseCase(repository),
      rescheduleTask: ReschedulePlannerTaskUseCase(repository),
      uploadAttachment: UploadPlannerAttachmentUseCase(repository),
      notes: PlannerNotesDependencies.create(dioClient),
      calendar: PlannerCalendarDependencies.create(dioClient, cacheStore),
      milestones: PlannerMilestonesDependencies.create(dioClient),
      goals: PlannerGoalsDependencies.create(dioClient),
      vision: PlannerVisionDependencies.create(dioClient),
    );
  }

  /// Pickers for linking work to a goal or milestone. Each loads the
  /// member's own records from the same API the list screens use.
  Future<List<PlannerLinkOption>> taskOptions() async {
    final page = await getTasks(filter: PlannerTaskFilter.open);
    return [for (final t in page.items) PlannerLinkOption(id: t.id, label: t.title)];
  }

  Future<List<PlannerLinkOption>> noteOptions() async {
    final page = await notes.getNotes(filter: PlannerNoteFilter.all);
    return [for (final n in page.items) PlannerLinkOption(id: n.id, label: n.title)];
  }

  Future<List<PlannerLinkOption>> milestoneOptions() async {
    final page = await milestones.getMilestones(view: PlannerMilestoneView.keyDates);
    return [for (final m in page.items) PlannerLinkOption(id: m.id, label: m.title)];
  }

  Future<List<PlannerLinkOption>> goalOptions() async {
    final page = await goals.getGoals(filter: PlannerGoalFilter.active);
    return [for (final g in page.items) PlannerLinkOption(id: g.id, label: g.name)];
  }
}
