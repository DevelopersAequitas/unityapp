import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/planner_action_item_entity.dart';
import '../../domain/usecases/create_task_from_action_item_usecase.dart';
import 'planner_note_action_events.dart';
import 'planner_note_editor_event.dart';
import 'planner_note_editor_state.dart';

/// Checklist handling for [PlannerNoteEditorBloc], kept apart to stay small.
mixin PlannerNoteActionItemHandlers
    on Bloc<PlannerNoteEditorEvent, PlannerNoteEditorState> {
  CreateTaskFromActionItemUseCase get createTaskFromItem;

  int _localIds = 0;

  void registerActionItemHandlers() {
    on<PlannerActionItemAdded>(_onItemAdded);
    on<PlannerActionItemTextChanged>(
      (e, emit) => _editItem(emit, e.itemId, (i) => i.copyWith(text: e.text)),
    );
    on<PlannerActionItemToggled>(
      (e, emit) =>
          _editItem(emit, e.itemId, (i) => i.copyWith(isDone: !i.isDone)),
    );
    on<PlannerActionItemRemoved>(
      (e, emit) => emit(
        state.copyWith(
          actionItems: state.actionItems
              .where((i) => i.id != e.itemId)
              .toList(),
        ),
      ),
    );
    on<PlannerActionItemTaskRequested>(_onTaskRequested);
  }

  void _onItemAdded(
    PlannerActionItemAdded event,
    Emitter<PlannerNoteEditorState> emit,
  ) {
    final item = PlannerActionItemEntity(id: 'new_${_localIds++}', text: '');
    emit(state.copyWith(actionItems: [...state.actionItems, item]));
  }

  void _editItem(
    Emitter<PlannerNoteEditorState> emit,
    String id,
    PlannerActionItemEntity Function(PlannerActionItemEntity) change,
  ) {
    emit(
      state.copyWith(
        actionItems: [
          for (final i in state.actionItems) i.id == id ? change(i) : i,
        ],
      ),
    );
  }

  Future<void> _onTaskRequested(
    PlannerActionItemTaskRequested event,
    Emitter<PlannerNoteEditorState> emit,
  ) async {
    final noteId = state.noteId;
    if (noteId == null || state.creatingTaskFor != null) return;
    emit(state.copyWith(creatingTaskFor: () => event.itemId));
    try {
      final task = await createTaskFromItem(noteId, event.itemId);
      final items = [
        for (final i in state.actionItems)
          i.id == event.itemId ? i.copyWith(taskId: task.id) : i,
      ];
      emit(
        state.copyWith(
          actionItems: items,
          didChange: true,
          creatingTaskFor: () => null,
        ),
      );
      emit(state.copyWith(infoMessage: 'Task created'));
      emit(state.copyWith());
    } catch (e, st) {
      emit(state.copyWith(creatingTaskFor: () => null));
      emit(
        state.copyWith(errorMessage: AppErrorHandler.getDisplayMessage(e, st)),
      );
    }
  }
}
