import '../../domain/entities/planner_goal_enums.dart';

/// Wire names for the goal enums (snake_case, as the API uses).
class PlannerGoalKeys {
  const PlannerGoalKeys._();

  static const _types = {
    PlannerTargetType.currency: 'currency',
    PlannerTargetType.count: 'count',
    PlannerTargetType.percentage: 'percentage',
    PlannerTargetType.reduction: 'reduction',
    PlannerTargetType.yesNo: 'yes_no',
    PlannerTargetType.taskCompletion: 'task_completion',
    PlannerTargetType.frequency: 'frequency',
  };
  static const _sources = {
    PlannerGoalSource.none: 'none',
    PlannerGoalSource.dealsReceived: 'deals_received',
    PlannerGoalSource.referralsGiven: 'referrals_given',
    PlannerGoalSource.referralsReceived: 'referrals_received',
    PlannerGoalSource.connections: 'connections',
    PlannerGoalSource.oneToOnes: 'one_to_ones',
    PlannerGoalSource.tasksCompleted: 'tasks_completed',
  };
  static const _statuses = {
    PlannerGoalStatus.onTrack: 'on_track',
    PlannerGoalStatus.atRisk: 'at_risk',
    PlannerGoalStatus.achieved: 'achieved',
    PlannerGoalStatus.closed: 'closed',
  };

  static String type(PlannerTargetType v) => _types[v]!;

  static String source(PlannerGoalSource v) => _sources[v]!;

  static PlannerTargetType typeOf(dynamic raw) =>
      _find(_types, raw, PlannerTargetType.count);

  static PlannerGoalSource sourceOf(dynamic raw) =>
      _find(_sources, raw, PlannerGoalSource.none);

  static PlannerGoalStatus statusOf(dynamic raw) =>
      _find(_statuses, raw, PlannerGoalStatus.onTrack);

  static PlannerGoalCategory categoryOf(dynamic raw) {
    for (final c in PlannerGoalCategory.values) {
      if (c.name == raw) return c;
    }
    return PlannerGoalCategory.custom;
  }

  static PlannerTrackingMode trackingOf(dynamic raw) {
    for (final t in PlannerTrackingMode.values) {
      if (t.name == raw) return t;
    }
    return PlannerTrackingMode.manual;
  }

  static T _find<T>(Map<T, String> map, dynamic raw, T fallback) {
    for (final e in map.entries) {
      if (e.value == raw) return e.key;
    }
    return fallback;
  }
}
