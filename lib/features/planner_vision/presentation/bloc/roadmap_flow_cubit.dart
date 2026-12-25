import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/planner_vision_dependencies.dart';
import '../../../../core/utils/app_error_handler.dart';
import '../../../planner_goals/domain/entities/goal_params.dart';
import '../../../planner_goals/domain/entities/planner_goal_enums.dart';
import '../../../planner_goals/domain/usecases/create_planner_goal_usecase.dart';
import '../../domain/entities/roadmap_entities.dart';
import '../../domain/entities/vision_entities.dart';
import '../utils/roadmap_question.dart';
import 'roadmap_flow_state.dart';

/// Walks through the roadmap one question at a time and saves as it goes.
class RoadmapFlowCubit extends Cubit<RoadmapFlowState> {
  RoadmapFlowCubit({required this.vision, required this.createGoal, this.start})
    : super(const RoadmapFlowState());
  final PlannerVisionDependencies vision;
  final CreatePlannerGoalUseCase createGoal;
  final RoadmapStep? start;

  Future<void> load() async {
    emit(const RoadmapFlowState());
    try {
      final roadmap = await vision.getRoadmap();
      if (isClosed) return;
      final step = start ?? roadmap.nextStep;
      if (step == null) {
        emit(RoadmapFlowState(roadmap: roadmap, isAtEnd: true));
      } else {
        _show(roadmap, step);
      }
    } catch (e, st) {
      if (isClosed) return;
      emit(
        RoadmapFlowState(loadError: AppErrorHandler.getDisplayMessage(e, st)),
      );
    }
  }

  void typed(String text) => emit(state.copyWith(draft: text));

  /// Saves what was typed, then moves on.
  Future<void> next() async {
    if (state.isBusy || !await saveDraft()) return;
    await _advance();
  }

  /// Whether it is safe to leave this question.
  Future<bool> saveDraft() async {
    final question = state.question;
    if (question == null ||
        state.isAtEnd ||
        question.input != RoadmapInput.text) {
      return true;
    }
    return _saveText(question);
  }

  Future<void> skip() async {
    if (!state.isBusy) await _advance();
  }

  Future<void> back() async {
    if (state.isBusy || !await saveDraft()) return;
    if (state.isAtEnd) {
      _go(state.questions.length - 1);
    } else if (state.index > 0) {
      _go(state.index - 1);
    }
  }

  Future<void> jumpTo(RoadmapStep step) async {
    if (await saveDraft()) _show(state.roadmap!, step);
  }

  Future<bool> addEntry(VisionEntryKind kind, Map<String, String> fields) =>
      _act(() => vision.saveEntry(kind, null, fields));

  Future<bool> updateEntry(
    VisionEntryEntity entry,
    Map<String, String> fields,
  ) => _act(
    () => vision.saveEntry(entry.kind, entry.id, {...entry.fields, ...fields}),
  );

  Future<bool> deleteEntry(VisionEntryEntity entry) =>
      _act(() => vision.deleteEntry(entry.kind, entry.id));

  /// Fills the first free slot of the four.
  Future<bool> pickGoal(VisionEntryEntity wish) {
    final used = {for (final p in state.roadmap!.priorities) p.slot};
    final slot = [1, 2, 3, 4].firstWhere((s) => !used.contains(s));
    return _act(
      () => vision.assignPriority(wish.id, slot, wish.field('title')),
    );
  }

  Future<bool> dropGoal(VisionPriorityEntity goal) =>
      _act(() => vision.removePriority(goal.id));

  Future<bool> refresh() => _act(() async {});

  /// Ends the roadmap and, if asked, turns the top goals into real ones.
  Future<void> finish(RoadmapReview review, {required bool addGoals}) async {
    final isDone = await _act(() async {
      if (addGoals) await _createGoals();
      await vision.updateRoadmap(
        RoadmapChange(review: review, isFinishing: true),
      );
    });
    if (isDone) emit(state.copyWith(isClosing: true));
  }

  Future<void> _createGoals() async {
    final now = DateTime.now();
    for (final goal in state.roadmap!.priorities) {
      // One that is there already is not made twice.
      if (goal.goalId != null) continue;
      await createGoal(
        SavePlannerGoalParams(
          name: goal.ideaTitle,
          category: PlannerGoalCategory.custom,
          measureKey: 'custom',
          targetType: PlannerTargetType.yesNo,
          baseline: 0,
          target: 1,
          periodStart: DateTime(now.year, now.month, now.day),
          periodEnd: DateTime(now.year + 1, now.month, now.day),
          priorityId: goal.id,
        ),
      );
    }
  }

  Future<bool> _saveText(RoadmapQuestion question) async {
    final text = state.draft.trim();
    if (text == question.saved(state.roadmap!)) return true;
    final section = question.section;
    return _act(
      () => section == null
          ? vision.saveEntry(VisionEntryKind.profile, null, {
              question.field: text,
            })
          : vision.savePrioritySection(question.goal!.id, section, {
              question.field: text,
            }),
    );
  }

  /// Leaving a step without an answer marks it as skipped, so Continue does
  /// not come back to it.
  Future<void> _advance() async {
    final questions = state.questions;
    final step = questions[state.index].step;
    final next = state.index + 1;
    final leaves = next >= questions.length || questions[next].step != step;
    if (leaves && state.roadmap!.statuses[step] == RoadmapStepStatus.todo) {
      final isSaved = await _act(
        () => vision.updateRoadmap(RoadmapChange(skipStep: step)),
      );
      if (!isSaved) return;
    }
    _go(next);
  }

  void _show(RoadmapEntity roadmap, RoadmapStep step) {
    emit(state.copyWith(roadmap: roadmap));
    _go(RoadmapQuestion.indexOf(state.questions, step));
  }

  void _go(int index) {
    final questions = state.questions;
    if (index >= questions.length) {
      emit(state.copyWith(isAtEnd: true));
      return;
    }
    emit(
      state.copyWith(
        index: index,
        isAtEnd: false,
        draft: questions[index].saved(state.roadmap!),
      ),
    );
  }

  /// Does one thing, then reads the roadmap again, so the steps stay right.
  Future<bool> _act(Future<void> Function() action) async {
    if (state.isBusy) return false;
    emit(state.copyWith(isBusy: true));
    try {
      await action();
      final roadmap = await vision.getRoadmap();
      if (isClosed) return false;
      emit(state.copyWith(roadmap: roadmap, isBusy: false));
      return true;
    } catch (e, st) {
      if (isClosed) return false;
      emit(
        state.copyWith(
          isBusy: false,
          actionError: AppErrorHandler.getDisplayMessage(e, st),
        ),
      );
      return false;
    }
  }
}
