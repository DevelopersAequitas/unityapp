import '../../../activity_planner/data/models/planner_json.dart';
import '../../domain/entities/goal_params.dart';
import 'planner_goal_keys.dart';

class PlannerGoalRequestModel {
  const PlannerGoalRequestModel._();

  static Map<String, dynamic> save(SavePlannerGoalParams p) => {
    'name': p.name.trim(),
    'category': p.category.name,
    'measure': p.measureKey,
    'target_type': PlannerGoalKeys.type(p.targetType),
    'currency': 'INR',
    'baseline_value': p.baseline,
    'target_value': p.target,
    'period_start': PlannerJson.formatDate(p.periodStart),
    'period_end': PlannerJson.formatDate(p.periodEnd),
    'tracking_mode': p.tracking.name,
    'source': PlannerGoalKeys.source(p.source),
    'visibility': 'private',
    'check_in': p.checkInWeekday == null
        ? null
        : {
            'weekday': p.checkInWeekday,
            'minutes_after_midnight': p.checkInMinutes ?? 540,
            'utc_offset_minutes': DateTime.now().timeZoneOffset.inMinutes,
          },
    'task_ids': p.taskIds,
    'note_ids': p.noteIds,
    'milestone_ids': p.milestoneIds,
    'parent_goal_id': p.parentGoalId,
    'priority_id': p.priorityId,
  };

  static Map<String, dynamic> checkIn(AddCheckInParams p) => {
    'value': p.value,
    'date': PlannerJson.formatDate(p.date),
    'reference': p.reference,
    'note': p.note,
  };

  static Map<String, dynamic> review(SubmitReviewParams p) => {
    'decision': p.decision.name,
    'helped': p.helped,
    'blocked': p.blocked,
    'next_action': p.nextAction,
    if (p.newTarget != null) 'new_target_value': p.newTarget,
    if (p.newPeriodEnd != null)
      'new_period_end': PlannerJson.formatDate(p.newPeriodEnd!),
    'reason': p.reason,
  };

  static Map<String, dynamic> achievement(SaveAchievementParams p) => {
    'audience': p.audience.name,
    'share': p.share,
  };
}
