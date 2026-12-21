import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_task_details.dart';
import '../../domain/usecases/upload_planner_attachment_usecase.dart';
import 'planner_task_editor_event.dart';
import 'planner_task_editor_state.dart';

/// The optional detail sections of the editor: subtasks, repeat, tags,
/// links and attachments.
mixin PlannerTaskEditorDetails
    on Bloc<PlannerTaskEditorEvent, PlannerTaskEditorState> {
  UploadPlannerAttachmentUseCase get uploadAttachment;

  void registerDetailHandlers() {
    on<PlannerEditorDetailsChanged>(
      (e, emit) => emit(state.copyWith(details: e.details)),
    );
    on<PlannerEditorDetailsToggled>(
      (e, emit) => emit(state.copyWith(showDetails: !state.showDetails)),
    );
    on<PlannerEditorScopeChanged>(
      (e, emit) => emit(state.copyWith(scope: e.scope)),
    );
    on<PlannerEditorAttachmentPicked>(_onAttachmentPicked);
  }

  /// Blank subtasks and tags are dropped before saving.
  PlannerTaskDetails cleanedDetails(PlannerTaskDetails d) => d.copyWith(
    subtasks: d.subtasks.where((s) => s.title.trim().isNotEmpty).toList(),
    tags: d.tags.where((t) => t.trim().isNotEmpty).toList(),
  );

  Future<void> _onAttachmentPicked(
    PlannerEditorAttachmentPicked event,
    Emitter<PlannerTaskEditorState> emit,
  ) async {
    if (state.isUploading) return;
    emit(state.copyWith(isUploading: true));
    try {
      final file = await uploadAttachment(event.path);
      emit(
        state.copyWith(
          isUploading: false,
          details: state.details.copyWith(
            attachments: [...state.details.attachments, file],
          ),
        ),
      );
    } catch (e, st) {
      emit(
        state.copyWith(
          isUploading: false,
          status: PlannerEditorStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
      emit(state.copyWith(status: PlannerEditorStatus.editing));
    }
  }
}
