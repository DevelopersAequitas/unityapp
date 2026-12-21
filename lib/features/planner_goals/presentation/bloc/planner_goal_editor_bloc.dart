import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../activity_planner/domain/entities/planner_link_option.dart';
import '../../domain/entities/goal_params.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../../domain/usecases/create_planner_goal_usecase.dart';
import '../../domain/usecases/update_planner_goal_usecase.dart';
import 'planner_goal_editor_event.dart';
import 'planner_goal_editor_state.dart';

class PlannerGoalEditorBloc
    extends Bloc<PlannerGoalEditorEvent, PlannerGoalEditorState> {
  final CreatePlannerGoalUseCase createGoal;
  final UpdatePlannerGoalUseCase updateGoal;

  PlannerGoalEditorBloc({
    required this.createGoal,
    required this.updateGoal,
    required PlannerGoalEditorState initial,
  }) : super(initial) {
    on<GoalStepRequested>(_onStep);
    on<GoalPresetChosen>(_onPreset);
    on<GoalNameChanged>((e, emit) => emit(state.copyWith(name: e.value)));
    on<GoalTypeChanged>((e, emit) => emit(state.copyWith(targetType: e.value)));
    on<GoalBaselineChanged>(
      (e, emit) => emit(state.copyWith(baseline: e.value)),
    );
    on<GoalTargetChanged>(
      (e, emit) => emit(state.copyWith(target: () => e.value)),
    );
    on<GoalPeriodChanged>(
      (e, emit) => emit(state.copyWith(periodStart: e.start, periodEnd: e.end)),
    );
    on<GoalTrackingChanged>(_onTracking);
    on<GoalSourceChanged>((e, emit) => emit(state.copyWith(source: e.source)));
    on<GoalCheckInChanged>(
      (e, emit) => emit(
        state.copyWith(
          checkInWeekday: () => e.weekday,
          checkInMinutes: e.minutes,
        ),
      ),
    );
    on<GoalLinkToggled>(_onLink);
    on<GoalSubmitted>(_onSubmitted);
  }

  void _onStep(GoalStepRequested e, Emitter<PlannerGoalEditorState> emit) {
    if (e.step > 0 && state.preset == null && !state.isEditing) return;
    if (e.step > 1 && !state.stepOneValid) {
      emit(state.copyWith(step: 1, showErrors: true));
      return;
    }
    emit(state.copyWith(step: e.step));
  }

  void _onPreset(GoalPresetChosen e, Emitter<PlannerGoalEditorState> emit) {
    final p = e.preset;
    emit(
      state.copyWith(
        preset: p,
        targetType: p.type,
        source: p.source,
        tracking: p.canAutomate
            ? PlannerTrackingMode.automatic
            : PlannerTrackingMode.manual,
        name: state.name.isEmpty && p.key != 'custom' ? '' : state.name,
        step: 1,
      ),
    );
  }

  void _onTracking(
    GoalTrackingChanged e,
    Emitter<PlannerGoalEditorState> emit,
  ) {
    final needsSource = e.mode != PlannerTrackingMode.manual;
    emit(
      state.copyWith(
        tracking: e.mode,
        source: needsSource
            ? (state.source == PlannerGoalSource.none
                  ? (state.preset?.source ?? PlannerGoalSource.none)
                  : state.source)
            : PlannerGoalSource.none,
      ),
    );
  }

  void _onLink(GoalLinkToggled e, Emitter<PlannerGoalEditorState> emit) {
    List<PlannerLinkOption> toggle(List<PlannerLinkOption> list) =>
        list.any((o) => o.id == e.option.id)
        ? list.where((o) => o.id != e.option.id).toList()
        : [...list, e.option];
    switch (e.kind) {
      case PlannerLinkKind.task:
        emit(state.copyWith(tasks: toggle(state.tasks)));
      case PlannerLinkKind.note:
        emit(state.copyWith(notes: toggle(state.notes)));
      case PlannerLinkKind.milestone:
        emit(state.copyWith(milestones: toggle(state.milestones)));
    }
  }

  Future<void> _onSubmitted(
    GoalSubmitted event,
    Emitter<PlannerGoalEditorState> emit,
  ) async {
    if (state.status == PlannerGoalEditorStatus.saving) return;
    if (!state.stepOneValid) {
      emit(state.copyWith(step: 1, showErrors: true));
      return;
    }
    emit(state.copyWith(status: PlannerGoalEditorStatus.saving));
    final params = _params();
    try {
      final id = state.goalId;
      id == null ? await createGoal(params) : await updateGoal(id, params);
      emit(state.copyWith(status: PlannerGoalEditorStatus.saved));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerGoalEditorStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }

  SavePlannerGoalParams _params() {
    final preset = state.preset;
    return SavePlannerGoalParams(
      name: state.name,
      category: preset?.category ?? PlannerGoalCategory.custom,
      measureKey: preset?.key ?? 'custom',
      targetType: state.targetType,
      baseline: state.needsNumbers ? state.baseline : 0,
      target: state.needsNumbers ? state.target ?? 0 : 1,
      periodStart: state.periodStart,
      periodEnd: state.periodEnd,
      tracking: state.tracking,
      source: state.source,
      checkInWeekday: state.checkInWeekday,
      checkInMinutes: state.checkInMinutes,
      taskIds: state.tasks.map((o) => o.id).toList(),
      noteIds: state.notes.map((o) => o.id).toList(),
      milestoneIds: state.milestones.map((o) => o.id).toList(),
      parentGoalId: state.seed.parentGoalId,
      priorityId: state.seed.priorityId,
    );
  }
}
