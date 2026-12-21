import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/save_planner_note_params.dart';
import '../../domain/usecases/create_planner_note_usecase.dart';
import '../../domain/usecases/create_task_from_action_item_usecase.dart';
import '../../domain/usecases/delete_planner_note_usecase.dart';
import '../../domain/usecases/summarize_note_usecase.dart';
import '../../domain/usecases/update_planner_note_usecase.dart';
import '../../../activity_planner/domain/usecases/upload_planner_attachment_usecase.dart';
import '../../../activity_planner/presentation/templates/planner_template.dart';
import 'planner_note_action_item_handlers.dart';
import 'planner_note_editor_event.dart';
import 'planner_note_ai_handlers.dart';
import 'planner_note_extras_handlers.dart';
import 'planner_note_editor_state.dart';

class PlannerNoteEditorBloc
    extends Bloc<PlannerNoteEditorEvent, PlannerNoteEditorState>
    with
        PlannerNoteActionItemHandlers,
        PlannerNoteExtrasHandlers,
        PlannerNoteAiHandlers {
  final CreatePlannerNoteUseCase createNote;
  final UpdatePlannerNoteUseCase updateNote;
  final DeletePlannerNoteUseCase deleteNote;
  @override
  final CreateTaskFromActionItemUseCase createTaskFromItem;
  @override
  final UploadPlannerAttachmentUseCase uploadAttachment;
  @override
  @override
  final SummarizeNoteUseCase summarizeNote;

  PlannerNoteEditorBloc({
    required this.createNote,
    required this.updateNote,
    required this.deleteNote,
    required this.createTaskFromItem,
    required this.uploadAttachment,
    required this.summarizeNote,
    PlannerNoteEntity? initialNote,
    PlannerTemplate? template,
  }) : super(PlannerNoteEditorState.start(initialNote, template)) {
    on<PlannerNoteTitleChanged>(
      (e, emit) => emit(
        state.copyWith(
          title: e.value,
          showTitleError: e.value.trim().isEmpty && state.showTitleError,
        ),
      ),
    );
    on<PlannerNoteBodyChanged>(
      (e, emit) => emit(state.copyWith(body: e.value)),
    );
    on<PlannerNoteTemplateChanged>(
      (e, emit) => emit(state.copyWith(template: e.value)),
    );
    on<PlannerNotePinToggled>(
      (e, emit) => emit(state.copyWith(isPinned: !state.isPinned)),
    );
    on<PlannerNotePersonAdded>((e, emit) {
      if (state.people.any((p) => p.key == e.person.key)) return;
      emit(state.copyWith(people: [...state.people, e.person]));
    });
    on<PlannerNotePersonRemoved>(
      (e, emit) => emit(
        state.copyWith(
          people: state.people.where((p) => p.key != e.personId).toList(),
        ),
      ),
    );
    registerActionItemHandlers();
    registerExtrasHandlers();
    registerAiHandlers();
    on<PlannerNoteSubmitted>(_onSubmitted);
    on<PlannerNoteDeleteRequested>(_onDeleteRequested);
  }

  Future<void> _onSubmitted(
    PlannerNoteSubmitted event,
    Emitter<PlannerNoteEditorState> emit,
  ) async {
    if (state.status == PlannerNoteEditorStatus.saving) return;
    if (state.title.trim().isEmpty) {
      emit(state.copyWith(showTitleError: true));
      return;
    }
    emit(state.copyWith(status: PlannerNoteEditorStatus.saving));
    final params = SavePlannerNoteParams(
      title: state.title,
      template: state.template,
      body: state.body,
      isPinned: state.isPinned,
      personIds: [
        for (final p in state.people)
          if (!p.isExternal) p.id,
      ],
      externalPeople: state.people.where((p) => p.isExternal).toList(),
      actionItems: state.actionItems,
      extras: state.extras.copyWith(
        tags: [
          for (final t in state.extras.tags)
            if (t.trim().isNotEmpty) t.trim(),
        ],
      ),
    );
    await _run(emit, PlannerNoteEditorStatus.saved, () async {
      final id = state.noteId;
      if (id == null) {
        await createNote(params);
      } else {
        await updateNote(id, params);
      }
    });
  }

  Future<void> _onDeleteRequested(
    PlannerNoteDeleteRequested event,
    Emitter<PlannerNoteEditorState> emit,
  ) async {
    final id = state.noteId;
    if (id == null || state.status == PlannerNoteEditorStatus.saving) return;
    emit(state.copyWith(status: PlannerNoteEditorStatus.saving));
    await _run(emit, PlannerNoteEditorStatus.deleted, () => deleteNote(id));
  }

  Future<void> _run(
    Emitter<PlannerNoteEditorState> emit,
    PlannerNoteEditorStatus onSuccess,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      emit(state.copyWith(status: onSuccess, didChange: true));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerNoteEditorStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
