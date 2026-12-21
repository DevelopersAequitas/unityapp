enum PlannerGoalEditorStatus { editing, saving, saved, failure }

/// Values carried in from outside: a guided-plan priority or a parent goal.
class PlannerGoalSeed {
  final String? name;
  final String? priorityId;
  final String? parentGoalId;

  /// A ready-made measure, from a template. The editor opens past the choice.
  final String? measureKey;

  const PlannerGoalSeed({
    this.name,
    this.priorityId,
    this.parentGoalId,
    this.measureKey,
  });
}
