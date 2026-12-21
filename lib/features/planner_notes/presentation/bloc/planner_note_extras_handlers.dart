import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../activity_planner/domain/entities/planner_task_details.dart';
import '../../../activity_planner/domain/usecases/upload_planner_attachment_usecase.dart';
import '../../domain/entities/planner_note_extras.dart';
import 'planner_note_editor_event.dart';
import 'planner_note_editor_state.dart';
import 'planner_note_extras_events.dart';

/// Tags, files, voice clips and the reminder of a note.
mixin PlannerNoteExtrasHandlers
    on Bloc<PlannerNoteEditorEvent, PlannerNoteEditorState> {
  UploadPlannerAttachmentUseCase get uploadAttachment;

  void registerExtrasHandlers() {
    on<PlannerNoteModeChanged>((e, emit) => emit(state.copyWith(mode: e.mode)));
    on<PlannerNoteExtrasChanged>(
      (e, emit) => emit(state.copyWith(extras: e.extras)),
    );
    on<PlannerNoteFilePicked>(
      (e, emit) => _upload(
        emit,
        e.path,
        (file, extras) =>
            extras.copyWith(attachments: [...extras.attachments, file]),
      ),
    );
    on<PlannerNoteDraftRestored>(
      (e, emit) => emit(
        state.copyWith(
          title: e.title,
          body: e.body,
          bodyRevision: state.bodyRevision + 1,
          extras: state.extras.copyWith(voiceClips: e.clips),
        ),
      ),
    );
    on<PlannerNoteVoiceRecorded>(
      (e, emit) => _upload(emit, e.path, (file, extras) {
        return extras.copyWith(
          voiceClips: [
            ...extras.voiceClips,
            PlannerVoiceClip(url: file.url, seconds: e.seconds),
          ],
        );
      }),
    );
  }

  Future<void> _upload(
    Emitter<PlannerNoteEditorState> emit,
    String path,
    PlannerNoteExtras Function(PlannerAttachment file, PlannerNoteExtras extras)
    attach,
  ) async {
    if (state.isUploading) return;
    emit(state.copyWith(isUploading: true));
    try {
      final file = await uploadAttachment(path);
      emit(
        state.copyWith(isUploading: false, extras: attach(file, state.extras)),
      );
    } catch (e, st) {
      emit(
        state.copyWith(
          isUploading: false,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
