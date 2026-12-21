import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';

enum PlannerReviewStatus { editing, saving, saved, failure }

class PlannerGoalReviewState extends Equatable {
  final PlannerReviewDecision decision;
  final String helped;
  final String blocked;
  final String nextAction;
  final String reason;
  final double? newTarget;
  final DateTime? newPeriodEnd;
  final PlannerAudience audience;
  final bool share;
  final PlannerReviewStatus status;
  final bool showErrors;
  final String? errorMessage;
  final PlannerGoalEntity? result;

  const PlannerGoalReviewState({
    this.decision = PlannerReviewDecision.keep,
    this.helped = '',
    this.blocked = '',
    this.nextAction = '',
    this.reason = '',
    this.newTarget,
    this.newPeriodEnd,
    this.audience = PlannerAudience.self,
    this.share = false,
    this.status = PlannerReviewStatus.editing,
    this.showErrors = false,
    this.errorMessage,
    this.result,
  });

  /// Adjusting needs a reason, so the earlier plan is kept with its why.
  bool get adjustValid =>
      decision != PlannerReviewDecision.adjust ||
      (reason.trim().isNotEmpty && (newTarget != null || newPeriodEnd != null));

  PlannerGoalReviewState copyWith({
    PlannerReviewDecision? decision,
    String? helped,
    String? blocked,
    String? nextAction,
    String? reason,
    double? newTarget,
    DateTime? newPeriodEnd,
    PlannerAudience? audience,
    bool? share,
    PlannerReviewStatus? status,
    bool? showErrors,
    String? errorMessage,
    PlannerGoalEntity? result,
  }) {
    return PlannerGoalReviewState(
      decision: decision ?? this.decision,
      helped: helped ?? this.helped,
      blocked: blocked ?? this.blocked,
      nextAction: nextAction ?? this.nextAction,
      reason: reason ?? this.reason,
      newTarget: newTarget ?? this.newTarget,
      newPeriodEnd: newPeriodEnd ?? this.newPeriodEnd,
      audience: audience ?? this.audience,
      share: share ?? this.share,
      status: status ?? this.status,
      showErrors: showErrors ?? this.showErrors,
      errorMessage: errorMessage,
      result: result ?? this.result,
    );
  }

  @override
  List<Object?> get props => [
    decision,
    helped,
    blocked,
    nextAction,
    reason,
    newTarget,
    newPeriodEnd,
    audience,
    share,
    status,
    showErrors,
    errorMessage,
    result,
  ];
}

/// One edit at a time: the field name and its new value.
