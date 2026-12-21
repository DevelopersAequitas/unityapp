import 'package:equatable/equatable.dart';
import 'planner_goal_enums.dart';

class SavePlannerGoalParams extends Equatable {
  final String name;
  final PlannerGoalCategory category;
  final String measureKey;
  final PlannerTargetType targetType;
  final double baseline;
  final double target;
  final DateTime periodStart;
  final DateTime periodEnd;
  final PlannerTrackingMode tracking;
  final PlannerGoalSource source;
  final int? checkInWeekday;
  final int? checkInMinutes;
  final List<String> taskIds;
  final List<String> noteIds;
  final List<String> milestoneIds;
  final String? parentGoalId;

  /// Set when the goal comes from a guided-plan priority.
  final String? priorityId;

  const SavePlannerGoalParams({
    required this.name,
    required this.category,
    required this.measureKey,
    required this.targetType,
    required this.baseline,
    required this.target,
    required this.periodStart,
    required this.periodEnd,
    this.tracking = PlannerTrackingMode.manual,
    this.source = PlannerGoalSource.none,
    this.checkInWeekday,
    this.checkInMinutes,
    this.taskIds = const [],
    this.noteIds = const [],
    this.milestoneIds = const [],
    this.parentGoalId,
    this.priorityId,
  });

  @override
  List<Object?> get props => [
    name,
    category,
    measureKey,
    targetType,
    baseline,
    target,
    periodStart,
    periodEnd,
    tracking,
    source,
    checkInWeekday,
    checkInMinutes,
    taskIds,
    noteIds,
    milestoneIds,
    parentGoalId,
    priorityId,
  ];
}

class AddCheckInParams extends Equatable {
  final double value;
  final DateTime date;
  final String? reference;
  final String? note;

  const AddCheckInParams({
    required this.value,
    required this.date,
    this.reference,
    this.note,
  });

  @override
  List<Object?> get props => [value, date, reference, note];
}

/// The Monday review from the review cycle page. Reflections stay private.
class SubmitReviewParams extends Equatable {
  final PlannerReviewDecision decision;
  final String? helped;
  final String? blocked;
  final String? nextAction;

  /// Required when adjusting. The earlier target and date are kept.
  final double? newTarget;
  final DateTime? newPeriodEnd;
  final String? reason;

  const SubmitReviewParams({
    required this.decision,
    this.helped,
    this.blocked,
    this.nextAction,
    this.newTarget,
    this.newPeriodEnd,
    this.reason,
  });

  @override
  List<Object?> get props => [
    decision,
    helped,
    blocked,
    nextAction,
    newTarget,
    newPeriodEnd,
    reason,
  ];
}

class SaveAchievementParams extends Equatable {
  final PlannerAudience audience;
  final bool share;

  const SaveAchievementParams({required this.audience, this.share = false});

  @override
  List<Object?> get props => [audience, share];
}
