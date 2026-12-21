import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../planner_notes/domain/entities/planner_note_entity.dart';
import '../../../planner_notes/domain/entities/save_planner_note_params.dart';
import '../../../planner_notes/domain/usecases/create_planner_note_usecase.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/save_planner_task_params.dart';
import '../../domain/usecases/create_planner_task_usecase.dart';
import '../capture/planner_capture_models.dart';
import '../capture/planner_capture_parser.dart';
import 'planner_capture_state.dart';

export 'planner_capture_state.dart';

/// One line of text becomes a task, note or reminder in a single step. Goals
/// and milestones hand over to their editor with the words already in.
class PlannerCaptureCubit extends Cubit<PlannerCaptureState> {
  final CreatePlannerTaskUseCase _createTask;
  final CreatePlannerNoteUseCase _createNote;

  PlannerCaptureCubit({
    required CreatePlannerTaskUseCase createTask,
    required CreatePlannerNoteUseCase createNote,
    PlannerCaptureType? start,
  }) : _createTask = createTask,
       _createNote = createNote,
       super(PlannerCaptureState(preferred: start));

  /// The open tab's type, used only when the text gives no clue.
  void prefer(PlannerCaptureType? type) => emit(state.withPreferred(type));

  /// Back to an empty box, after a capture was saved.
  void reset() => emit(PlannerCaptureState(preferred: state.preferred));

  void textChanged(String text) => emit(
    state.copyWith(
      text: text,
      parsed: PlannerCaptureParser.parse(text, DateTime.now()),
    ),
  );

  void typeChosen(PlannerCaptureType type) =>
      emit(state.copyWith(chosenType: type));

  void whenChosen(DateTime? when, {required bool hasTime}) => emit(
    state.copyWith(
      whenChosen: true,
      chosenWhen: () => when,
      chosenHasTime: hasTime,
    ),
  );

  void priorityChosen(PlannerTaskPriority? priority) => emit(
    priority == null
        ? PlannerCaptureState(
            text: state.text,
            parsed: state.parsed,
            preferred: state.preferred,
            chosenType: state.chosenType,
            whenChosen: state.whenChosen,
            chosenWhen: state.chosenWhen,
            chosenHasTime: state.chosenHasTime,
            reminderMinutes: state.reminderMinutes,
            reminderDays: state.reminderDays,
            pinned: state.pinned,
            meeting: state.meeting,
          )
        : state.copyWith(chosenPriority: priority),
  );

  /// A reminder before a task is due, in minutes. Null removes it.
  void reminderChosen(int? minutes) =>
      emit(state.copyWith(reminderMinutes: () => minutes));

  /// A reminder before a milestone, in days. Null removes it.
  void reminderDaysChosen(int? days) =>
      emit(state.copyWith(reminderDays: () => days));

  void pinToggled() => emit(state.copyWith(pinned: !state.pinned));

  void meetingToggled() => emit(state.copyWith(meeting: !state.meeting));

  /// Starts from what the member already set, for the review sheet.
  void seed(PlannerCaptureOptions o) => emit(
    state.copyWith(
      whenChosen: o.when != null,
      chosenWhen: () => o.when,
      chosenHasTime: o.hasTime,
      chosenPriority: o.priority,
      reminderMinutes: () => o.reminderMinutes,
      reminderDays: () => o.reminderDays,
      pinned: o.pinned,
      meeting: o.meeting,
    ),
  );

  Future<void> submit() async {
    if (!state.canSave) return;
    final type = state.type;
    if (type == PlannerCaptureType.goal ||
        type == PlannerCaptureType.milestone) {
      return _finish(saved: false);
    }
    emit(state.copyWith(status: PlannerCaptureStatus.saving));
    try {
      if (type == PlannerCaptureType.note) {
        await _createNote(_noteParams());
      } else {
        await _createTask(_taskParams(type));
      }
      _finish(saved: true);
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerCaptureStatus.failed,
          error: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  void _finish({required bool saved}) => emit(
    state.copyWith(
      status: PlannerCaptureStatus.done,
      outcome: PlannerCaptureOutcome(
        type: state.type,
        title: state.title,
        when: state.when,
        reminderDays: [if (state.reminderDays != null) state.reminderDays!],
        saved: saved,
      ),
    ),
  );

  SavePlannerTaskParams _taskParams(PlannerCaptureType type) {
    final when = state.when;
    return SavePlannerTaskParams(
      title: state.title,
      dueAt: when,
      isAllDay: when != null && !state.hasTime,
      priority: state.priority,
      // A reminder needs a due date to count from.
      reminderOffsets: type == PlannerCaptureType.reminder
          ? const [0]
          : (when != null && state.reminderMinutes != null
                ? [state.reminderMinutes!]
                : const []),
    );
  }

  /// A short line is the title. Longer text keeps its first words as the
  /// title and all of it as the body.
  SavePlannerNoteParams _noteParams() {
    final text = state.title;
    final firstLine = text.split('\n').first.trim();
    final short = firstLine.length > 60
        ? '${firstLine.substring(0, 57).trimRight()}...'
        : firstLine;
    return SavePlannerNoteParams(
      title: short,
      body: short == text ? '' : text,
      isPinned: state.pinned,
      template: state.meeting
          ? PlannerNoteTemplate.meeting
          : PlannerNoteTemplate.general,
    );
  }
}
