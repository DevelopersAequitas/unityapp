import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/save_planner_task_params.dart';
import '../../domain/entities/planner_repeat_math.dart';
import '../../domain/usecases/create_planner_task_usecase.dart';
import '../../domain/usecases/delete_planner_task_usecase.dart';
import '../../domain/usecases/update_planner_task_usecase.dart';
import '../../domain/usecases/upload_planner_attachment_usecase.dart';
import '../templates/planner_template.dart';
import 'planner_task_editor_details.dart';
import 'planner_task_editor_event.dart';
import 'planner_task_editor_state.dart';

class PlannerTaskEditorBloc
    extends Bloc<PlannerTaskEditorEvent, PlannerTaskEditorState>
    with PlannerTaskEditorDetails {
  final CreatePlannerTaskUseCase createTask;
  final UpdatePlannerTaskUseCase updateTask;
  final DeletePlannerTaskUseCase deleteTask;
  @override
  final UploadPlannerAttachmentUseCase uploadAttachment;

  PlannerTaskEditorBloc({
    required this.createTask,
    required this.updateTask,
    required this.deleteTask,
    required this.uploadAttachment,
    PlannerTaskEntity? initialTask,
    PlannerTemplate? template,
  }) : super(PlannerTaskEditorState.start(initialTask, template)) {
    on<PlannerEditorTitleChanged>(
      (e, emit) => emit(
        state.copyWith(
          title: e.value,
          showTitleError: e.value.trim().isEmpty && state.showTitleError,
        ),
      ),
    );
    on<PlannerEditorDescriptionChanged>(
      (e, emit) => emit(state.copyWith(description: e.value)),
    );
    on<PlannerEditorDueChanged>(_onDueChanged);
    on<PlannerEditorPriorityChanged>(
      (e, emit) => emit(state.copyWith(priority: e.value)),
    );
    on<PlannerEditorStatusChanged>(
      (e, emit) => emit(state.copyWith(taskStatus: e.value)),
    );
    on<PlannerEditorFollowUpChanged>(
      (e, emit) => emit(state.copyWith(isFollowUp: e.value)),
    );
    on<PlannerEditorReminderToggled>(_onReminderToggled);
    on<PlannerEditorPersonAdded>(_onPersonAdded);
    on<PlannerEditorPersonRemoved>(
      (e, emit) => emit(
        state.copyWith(
          people: state.people.where((p) => p.key != e.personId).toList(),
        ),
      ),
    );
    registerDetailHandlers();
    on<PlannerEditorSubmitted>(_onSubmitted);
    on<PlannerEditorDeleteRequested>(_onDeleteRequested);
  }

  void _onDueChanged(
    PlannerEditorDueChanged event,
    Emitter<PlannerTaskEditorState> emit,
  ) {
    final rule = state.details.repeat;
    final due = event.dueAt;
    emit(
      state.copyWith(
        dueAt: () => event.dueAt,
        isAllDay: event.isAllDay,
        // A repeat rule follows a date picked by hand.
        details: rule == null || due == null
            ? null
            : state.details.copyWith(
                repeat: () => PlannerRepeatMath.follow(rule, due),
              ),
        // Reminders are measured from the due moment, so they go with it.
        reminderOffsets: event.dueAt == null ? const [] : null,
      ),
    );
  }

  void _onReminderToggled(
    PlannerEditorReminderToggled event,
    Emitter<PlannerTaskEditorState> emit,
  ) {
    final current = [...state.reminderOffsets];
    if (!current.remove(event.offsetMinutes)) current.add(event.offsetMinutes);
    current.sort();
    emit(state.copyWith(reminderOffsets: current));
  }

  void _onPersonAdded(
    PlannerEditorPersonAdded event,
    Emitter<PlannerTaskEditorState> emit,
  ) {
    if (state.people.any((p) => p.key == event.person.key)) return;
    emit(state.copyWith(people: [...state.people, event.person]));
  }

  Future<void> _onSubmitted(
    PlannerEditorSubmitted event,
    Emitter<PlannerTaskEditorState> emit,
  ) async {
    if (state.status == PlannerEditorStatus.saving) return;
    if (state.title.trim().isEmpty) {
      emit(state.copyWith(showTitleError: true));
      return;
    }
    emit(state.copyWith(status: PlannerEditorStatus.saving));
    final params = SavePlannerTaskParams(
      title: state.title,
      description: state.description,
      dueAt: state.dueAt,
      isAllDay: state.isAllDay,
      priority: state.priority,
      status: state.taskStatus,
      reminderOffsets: state.reminderOffsets,
      personIds: [
        for (final p in state.people)
          if (!p.isExternal) p.id,
      ],
      externalPeople: state.people.where((p) => p.isExternal).toList(),
      details: cleanedDetails(state.details),
      scope: state.scope,
      isFollowUp: state.isFollowUp,
    );
    try {
      final id = state.taskId;
      if (id == null) {
        await createTask(params);
      } else {
        await updateTask(id, params);
      }
      emit(state.copyWith(status: PlannerEditorStatus.saved));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerEditorStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  Future<void> _onDeleteRequested(
    PlannerEditorDeleteRequested event,
    Emitter<PlannerTaskEditorState> emit,
  ) async {
    final id = state.taskId;
    if (id == null || state.status == PlannerEditorStatus.saving) return;
    emit(state.copyWith(status: PlannerEditorStatus.saving));
    try {
      await deleteTask(id);
      emit(state.copyWith(status: PlannerEditorStatus.deleted));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerEditorStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
