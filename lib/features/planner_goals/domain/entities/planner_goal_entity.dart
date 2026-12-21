import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_link_option.dart';
import 'planner_goal_enums.dart';

/// One earlier version of the plan. Adjusting a goal never erases these.
class PlannerGoalHistoryEntry extends Equatable {
  final DateTime at;
  final double previousTarget;
  final DateTime previousEnd;
  final String reason;

  const PlannerGoalHistoryEntry({
    required this.at,
    required this.previousTarget,
    required this.previousEnd,
    required this.reason,
  });

  @override
  List<Object?> get props => [at, previousTarget, previousEnd, reason];
}

class PlannerGoalEntity extends Equatable {
  final String id;
  final String name;
  final PlannerGoalCategory category;
  final String measureKey;
  final PlannerTargetType targetType;
  final double baseline;
  final double target;
  final double current;
  final DateTime periodStart;
  final DateTime periodEnd;
  final PlannerTrackingMode tracking;
  final PlannerGoalSource source;
  final PlannerGoalStatus status;
  final int? checkInWeekday;
  final int? checkInMinutes;
  final String? parentGoalId;
  final String? parentGoalName;
  final String? lastUpdate;
  final String? nextAction;
  final DateTime? achievedOn;
  final List<PlannerLinkOption> linkedTasks;
  final List<PlannerLinkOption> linkedNotes;
  final List<PlannerLinkOption> linkedMilestones;
  final List<PlannerGoalHistoryEntry> history;

  const PlannerGoalEntity({
    required this.id,
    required this.name,
    required this.category,
    required this.measureKey,
    required this.targetType,
    required this.baseline,
    required this.target,
    required this.current,
    required this.periodStart,
    required this.periodEnd,
    this.tracking = PlannerTrackingMode.manual,
    this.source = PlannerGoalSource.none,
    this.status = PlannerGoalStatus.onTrack,
    this.checkInWeekday,
    this.checkInMinutes,
    this.parentGoalId,
    this.parentGoalName,
    this.lastUpdate,
    this.nextAction,
    this.achievedOn,
    this.linkedTasks = const [],
    this.linkedNotes = const [],
    this.linkedMilestones = const [],
    this.history = const [],
  });

  bool get isAchieved => status == PlannerGoalStatus.achieved;

  bool get isClosed => status == PlannerGoalStatus.closed;

  bool get isOpen => !isAchieved && !isClosed;

  /// Share of the way from baseline to target, between 0 and 1.
  double get progress {
    double raw;
    switch (targetType) {
      case PlannerTargetType.yesNo:
        raw = current >= 1 ? 1 : 0;
      case PlannerTargetType.reduction:
        final span = baseline - target;
        raw = span <= 0 ? 0 : (baseline - current) / span;
      default:
        final span = target - baseline;
        raw = span == 0 ? 0 : (current - baseline) / span;
    }
    return raw.clamp(0.0, 1.0);
  }

  /// Where steady daily effort would put the member today. Not shown for
  /// measures that have no steady pace.
  double? expectedProgress(DateTime now) {
    if (targetType == PlannerTargetType.yesNo ||
        targetType == PlannerTargetType.frequency) {
      return null;
    }
    final total = periodEnd.difference(periodStart).inDays + 1;
    if (total <= 0) return null;
    final elapsed = _day(now).difference(periodStart).inDays + 1;
    return (elapsed / total).clamp(0.0, 1.0);
  }

  int daysLeft(DateTime now) =>
      periodEnd.difference(_day(now)).inDays.clamp(0, 100000);

  /// What is still to do, in the goal's own unit. Null for yes or no goals.
  double? get remaining {
    switch (targetType) {
      case PlannerTargetType.yesNo:
        return null;
      case PlannerTargetType.reduction:
        return (current - target).clamp(0.0, double.infinity);
      default:
        return (target - current).clamp(0.0, double.infinity);
    }
  }

  /// Amount needed each remaining day. Only for measures that add up.
  double? requiredPerDay(DateTime now) {
    final left = daysLeft(now);
    final rest = remaining;
    final adds =
        targetType == PlannerTargetType.currency ||
        targetType == PlannerTargetType.count ||
        targetType == PlannerTargetType.taskCompletion;
    if (!adds || rest == null || left <= 0) return null;
    return rest / left;
  }

  /// How far behind steady pace the member is, in the goal's unit.
  double? paceGap(DateTime now) {
    final expected = expectedProgress(now);
    final adds =
        targetType == PlannerTargetType.currency ||
        targetType == PlannerTargetType.count ||
        targetType == PlannerTargetType.taskCompletion;
    if (expected == null || !adds) return null;
    final shouldBe = baseline + (target - baseline) * expected;
    final gap = shouldBe - current;
    return gap > 0 ? gap : null;
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  @override
  List<Object?> get props => [
    id,
    name,
    category,
    measureKey,
    targetType,
    baseline,
    target,
    current,
    periodStart,
    periodEnd,
    tracking,
    source,
    status,
    checkInWeekday,
    checkInMinutes,
    parentGoalId,
    parentGoalName,
    lastUpdate,
    nextAction,
    achievedOn,
    linkedTasks,
    linkedNotes,
    linkedMilestones,
    history,
  ];
}
