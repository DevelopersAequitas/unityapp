import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../../domain/entities/planner_goal_presets.dart';
import 'planner_goal_editor_state.dart';

/// Starting points for the goal editor.
class PlannerGoalEditorStarts {
  const PlannerGoalEditorStarts._();

  static PlannerGoalEditorState initial(DateTime now, PlannerGoalSeed seed) {
    final quarterStart = DateTime(now.year, ((now.month - 1) ~/ 3) * 3 + 1);
    final preset = seed.measureKey == null
        ? null
        : PlannerGoalPresets.byKey(seed.measureKey!);
    return PlannerGoalEditorState(
      periodStart: quarterStart,
      periodEnd: DateTime(quarterStart.year, quarterStart.month + 3, 0),
      name: seed.name ?? '',
      seed: seed,
      preset: preset,
      step: preset == null ? 0 : 1,
      targetType: preset?.type ?? PlannerTargetType.count,
      source: preset?.source ?? PlannerGoalSource.none,
      tracking: preset != null && preset.canAutomate
          ? PlannerTrackingMode.automatic
          : PlannerTrackingMode.manual,
    );
  }

  static PlannerGoalEditorState from(PlannerGoalEntity g) {
    return PlannerGoalEditorState(
      goalId: g.id,
      step: 1,
      preset: PlannerGoalPresets.byKey(g.measureKey),
      name: g.name,
      targetType: g.targetType,
      baseline: g.baseline,
      target: g.target,
      periodStart: g.periodStart,
      periodEnd: g.periodEnd,
      tracking: g.tracking,
      source: g.source,
      checkInWeekday: g.checkInWeekday,
      checkInMinutes: g.checkInMinutes ?? 540,
      tasks: g.linkedTasks,
      notes: g.linkedNotes,
      milestones: g.linkedMilestones,
      seed: PlannerGoalSeed(parentGoalId: g.parentGoalId),
    );
  }
}

/// What must be filled in before the goal can be saved.
extension PlannerGoalEditorValidation on PlannerGoalEditorState {
  bool get isEditing => goalId != null;

  bool get needsNumbers => targetType != PlannerTargetType.yesNo;

  bool get nameValid => name.trim().isNotEmpty;

  bool get numbersValid =>
      !needsNumbers || (target != null && target != baseline);

  bool get periodValid => !periodEnd.isBefore(periodStart);

  bool get stepOneValid => nameValid && numbersValid && periodValid;
}
