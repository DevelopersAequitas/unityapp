import 'package:flutter/material.dart' show DateUtils;
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../activity_planner/domain/entities/planner_task_entity.dart';
import '../../../activity_planner/domain/usecases/update_planner_task_status_usecase.dart';
import '../../domain/entities/milestone_params.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../../domain/usecases/achieve_planner_milestone_usecase.dart';
import '../../domain/usecases/add_milestone_task_usecase.dart';
import '../../domain/usecases/reschedule_planner_milestone_usecase.dart';
import '../../domain/usecases/upload_milestone_evidence_usecase.dart';
import 'planner_milestone_achieve_events.dart';
import 'planner_milestone_detail_event.dart';
import 'planner_milestone_detail_state.dart';

class PlannerMilestoneDetailBloc
    extends Bloc<PlannerMilestoneDetailEvent, PlannerMilestoneDetailState> {
  final AddMilestoneTaskUseCase addTask;
  final UpdatePlannerTaskStatusUseCase updateTaskStatus;
  final AchievePlannerMilestoneUseCase achieve;
  final ReschedulePlannerMilestoneUseCase reschedule;
  final UploadMilestoneEvidenceUseCase uploadEvidence;

  PlannerMilestoneDetailBloc({
    required PlannerMilestoneEntity milestone,
    required this.addTask,
    required this.updateTaskStatus,
    required this.achieve,
    required this.reschedule,
    required this.uploadEvidence,
    DateTime? now,
  }) : super(
         PlannerMilestoneDetailState(
           milestone: milestone,
           achieveDate: DateUtils.dateOnly(now ?? DateTime.now()),
           achieveAnniversary: milestone.hasAnniversary,
         ),
       ) {
    on<MilestoneTaskAdded>(_onTaskAdded);
    on<MilestoneTaskToggled>(_onTaskToggled);
    on<MilestoneRescheduled>(
      (e, emit) => _guard(emit, () async {
        final updated = await reschedule(state.milestone.id, e.date);
        emit(state.copyWith(milestone: updated, didChange: true));
      }),
    );
    on<MilestoneAchieveDateChanged>(
      (e, emit) => emit(state.copyWith(achieveDate: e.date)),
    );
    on<MilestoneAchieveAnniversaryToggled>(
      (e, emit) =>
          emit(state.copyWith(achieveAnniversary: !state.achieveAnniversary)),
    );
    on<MilestoneEvidencePicked>(
      (e, emit) => emit(
        state.copyWith(evidencePath: () => e.path, evidenceName: () => e.name),
      ),
    );
    on<MilestoneAchieved>(_onAchieved);
  }

  Future<void> _onTaskAdded(
    MilestoneTaskAdded event,
    Emitter<PlannerMilestoneDetailState> emit,
  ) async {
    final title = event.title.trim();
    if (title.isEmpty) return;
    await _guard(emit, () async {
      final task = await addTask(state.milestone.id, title);
      final tasks = [
        ...state.milestone.tasks,
        PlannerMilestoneTaskEntity(id: task.id, title: task.title),
      ];
      emit(
        state.copyWith(
          milestone: state.milestone.withTasks(tasks),
          didChange: true,
        ),
      );
    });
  }

  Future<void> _onTaskToggled(
    MilestoneTaskToggled event,
    Emitter<PlannerMilestoneDetailState> emit,
  ) async {
    final current = state.milestone.tasks.firstWhere(
      (t) => t.id == event.taskId,
      orElse: () => const PlannerMilestoneTaskEntity(id: '', title: ''),
    );
    if (current.id.isEmpty) return;
    await _guard(emit, () async {
      await updateTaskStatus(
        current.id,
        current.isDone ? PlannerTaskStatus.todo : PlannerTaskStatus.completed,
      );
      final tasks = [
        for (final t in state.milestone.tasks)
          t.id == current.id ? t.copyWith(isDone: !t.isDone) : t,
      ];
      emit(
        state.copyWith(
          milestone: state.milestone.withTasks(tasks),
          didChange: true,
        ),
      );
    });
  }

  Future<void> _onAchieved(
    MilestoneAchieved event,
    Emitter<PlannerMilestoneDetailState> emit,
  ) async {
    await _guard(emit, () async {
      final path = state.evidencePath;
      final url = path == null ? null : await uploadEvidence(path);
      final updated = await achieve(
        state.milestone.id,
        AchieveMilestoneParams(
          actualDate: state.achieveDate,
          evidenceUrl: url,
          evidenceName: state.evidenceName,
          hasAnniversary: state.achieveAnniversary,
        ),
      );
      emit(
        state.copyWith(
          milestone: updated,
          didChange: true,
          infoMessage: 'Marked as achieved',
        ),
      );
    });
  }

  Future<void> _guard(
    Emitter<PlannerMilestoneDetailState> emit,
    Future<void> Function() action,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true));
    try {
      await action();
      emit(state.copyWith(isBusy: false));
    } catch (e, st) {
      emit(
        state.copyWith(
          isBusy: false,
          errorMessage: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
    }
  }
}
