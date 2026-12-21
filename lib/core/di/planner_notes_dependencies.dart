import '../../features/planner_notes/data/datasources/planner_notes_remote_datasource.dart';
import '../../features/planner_notes/data/repositories_impl/planner_notes_repository_impl.dart';
import '../../features/planner_notes/data/repositories_impl/meeting_draft_repository_impl.dart';
import '../../features/planner_notes/domain/repositories/meeting_draft_repository.dart';
import '../../features/planner_notes/domain/usecases/clear_meeting_draft_usecase.dart';
import '../../features/planner_notes/domain/usecases/load_meeting_draft_usecase.dart';
import '../../features/planner_notes/domain/usecases/save_meeting_draft_usecase.dart';
import '../../features/planner_notes/domain/usecases/create_planner_note_usecase.dart';
import '../../features/planner_notes/domain/usecases/create_task_from_action_item_usecase.dart';
import '../../features/planner_notes/domain/usecases/delete_planner_note_usecase.dart';
import '../../features/planner_notes/domain/usecases/get_planner_notes_usecase.dart';
import '../../features/planner_notes/domain/usecases/summarize_note_usecase.dart';
import '../../features/planner_notes/domain/usecases/update_planner_note_usecase.dart';
import '../network/dio_client.dart';

class PlannerNotesDependencies {
  final GetPlannerNotesUseCase getNotes;
  final CreatePlannerNoteUseCase createNote;
  final UpdatePlannerNoteUseCase updateNote;
  final DeletePlannerNoteUseCase deleteNote;
  final CreateTaskFromActionItemUseCase createTaskFromItem;
  final SummarizeNoteUseCase summarizeNote;
  final MeetingDraftRepository meetingDraft;
  final LoadMeetingDraftUseCase loadMeetingDraft;
  final SaveMeetingDraftUseCase saveMeetingDraft;
  final ClearMeetingDraftUseCase clearMeetingDraft;

  const PlannerNotesDependencies._({
    required this.getNotes,
    required this.createNote,
    required this.updateNote,
    required this.deleteNote,
    required this.createTaskFromItem,
    required this.summarizeNote,
    required this.meetingDraft,
    required this.loadMeetingDraft,
    required this.saveMeetingDraft,
    required this.clearMeetingDraft,
  });

  factory PlannerNotesDependencies.create(DioClient dioClient) {
    final repository = PlannerNotesRepositoryImpl(
      remoteDataSource: PlannerNotesRemoteDataSourceImpl(dioClient: dioClient),
    );
    final draft = MeetingDraftRepositoryImpl();
    return PlannerNotesDependencies._(
      getNotes: GetPlannerNotesUseCase(repository),
      createNote: CreatePlannerNoteUseCase(repository),
      updateNote: UpdatePlannerNoteUseCase(repository),
      deleteNote: DeletePlannerNoteUseCase(repository),
      createTaskFromItem: CreateTaskFromActionItemUseCase(repository),
      summarizeNote: SummarizeNoteUseCase(repository),
      meetingDraft: draft,
      loadMeetingDraft: LoadMeetingDraftUseCase(draft),
      saveMeetingDraft: SaveMeetingDraftUseCase(draft),
      clearMeetingDraft: ClearMeetingDraftUseCase(draft),
    );
  }
}
