import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/usecases/summarize_note_usecase.dart';
import 'planner_note_ai_events.dart';
import 'planner_note_editor_event.dart';
import 'planner_note_editor_state.dart';
import 'planner_note_extras_events.dart';

/// PG Genie helper: the note summary. It is optional and only runs when the
/// member taps the button.
mixin PlannerNoteAiHandlers
    on Bloc<PlannerNoteEditorEvent, PlannerNoteEditorState> {
  SummarizeNoteUseCase get summarizeNote;

  void registerAiHandlers() {
    on<PlannerNoteSummarizeRequested>(_onSummarize);
    on<PlannerNoteSummaryApplied>(_onApplied);
    on<PlannerNoteSummaryDismissed>(
      (e, emit) => emit(state.copyWith(summary: () => null)),
    );
  }

  Future<void> _onSummarize(
    PlannerNoteSummarizeRequested event,
    Emitter<PlannerNoteEditorState> emit,
  ) async {
    if (state.aiTask != PlannerNoteAiTask.none) return;
    emit(state.copyWith(aiTask: PlannerNoteAiTask.summarizing));
    try {
      final text = await summarizeNote(title: state.title, text: state.body);
      emit(state.copyWith(aiTask: PlannerNoteAiTask.none, summary: () => text));
    } catch (e, st) {
      _fail(emit, e, st);
    }
  }

  void _onApplied(
    PlannerNoteSummaryApplied event,
    Emitter<PlannerNoteEditorState> emit,
  ) {
    final summary = state.summary;
    if (summary == null) return;
    emit(
      state.copyWith(
        body: 'Summary: $summary\n\n${state.body}'.trimRight(),
        bodyRevision: state.bodyRevision + 1,
        summary: () => null,
      ),
    );
  }

  void _fail(Emitter<PlannerNoteEditorState> emit, Object e, StackTrace st) {
    emit(
      state.copyWith(
        aiTask: PlannerNoteAiTask.none,
        errorMessage: AppErrorHandler.getDisplayMessage(e, st),
      ),
    );
  }
}
