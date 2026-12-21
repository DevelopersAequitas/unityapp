import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../domain/entities/milestone_params.dart';
import '../../domain/usecases/create_planner_milestone_usecase.dart';
import '../../domain/usecases/delete_planner_milestone_usecase.dart';
import '../../domain/usecases/update_planner_milestone_usecase.dart';
import 'planner_milestone_editor_event.dart';
import 'planner_milestone_editor_state.dart';

class PlannerMilestoneEditorBloc
    extends Bloc<PlannerMilestoneEditorEvent, PlannerMilestoneEditorState> {
  final CreatePlannerMilestoneUseCase createMilestone;
  final UpdatePlannerMilestoneUseCase updateMilestone;
  final DeletePlannerMilestoneUseCase deleteMilestone;

  PlannerMilestoneEditorBloc({
    required this.createMilestone,
    required this.updateMilestone,
    required this.deleteMilestone,
    required PlannerMilestoneEditorState initial,
  }) : super(initial) {
    on<MilestoneTitleChanged>(
      (e, emit) => emit(state.copyWith(title: e.value)),
    );
    on<MilestoneDateChanged>(
      (e, emit) => emit(state.copyWith(targetDate: e.value)),
    );
    on<MilestoneGoalChanged>(
      (e, emit) => emit(state.copyWith(goal: () => e.goal)),
    );
    on<MilestonePersonChanged>(
      (e, emit) => emit(state.copyWith(person: () => e.person)),
    );
    on<MilestoneReminderToggled>((e, emit) {
      final days = [...state.reminderDays];
      days.contains(e.days) ? days.remove(e.days) : days.add(e.days);
      days.sort((a, b) => b.compareTo(a));
      emit(state.copyWith(reminderDays: days));
    });
    on<MilestoneAnniversaryToggled>(
      (e, emit) => emit(state.copyWith(hasAnniversary: !state.hasAnniversary)),
    );
    on<MilestoneSubmitted>(_onSubmitted);
    on<MilestoneDeleteRequested>(_onDelete);
  }

  Future<void> _onSubmitted(
    MilestoneSubmitted event,
    Emitter<PlannerMilestoneEditorState> emit,
  ) async {
    if (state.status == PlannerMilestoneEditorStatus.saving) return;
    if (!state.isValid) {
      emit(state.copyWith(showErrors: true));
      return;
    }
    emit(state.copyWith(status: PlannerMilestoneEditorStatus.saving));
    final params = SavePlannerMilestoneParams(
      title: state.title,
      targetDate: state.targetDate!,
      goalId: state.goal?.id,
      personId: state.person == null || state.person!.isExternal
          ? null
          : state.person!.id,
      externalPerson: state.person?.isExternal == true ? state.person : null,
      reminderDays: state.reminderDays,
      hasAnniversary: state.hasAnniversary,
    );
    await _run(emit, PlannerMilestoneEditorStatus.saved, () async {
      final id = state.milestoneId;
      id == null
          ? await createMilestone(params)
          : await updateMilestone(id, params);
    });
  }

  Future<void> _onDelete(
    MilestoneDeleteRequested event,
    Emitter<PlannerMilestoneEditorState> emit,
  ) async {
    final id = state.milestoneId;
    if (id == null || state.status == PlannerMilestoneEditorStatus.saving)
      return;
    emit(state.copyWith(status: PlannerMilestoneEditorStatus.saving));
    await _run(
      emit,
      PlannerMilestoneEditorStatus.deleted,
      () => deleteMilestone(id),
    );
  }

  Future<void> _run(
    Emitter<PlannerMilestoneEditorState> emit,
    PlannerMilestoneEditorStatus ok,
    Future<void> Function() action,
  ) async {
    try {
      await action();
      emit(state.copyWith(status: ok));
    } catch (e, st) {
      emit(
        state.copyWith(
          status: PlannerMilestoneEditorStatus.failure,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
