import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';

/// Display strings for goals. Pure formatting, no business rules.
class PlannerGoalFormatters {
  const PlannerGoalFormatters._();

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday', //
  ];

  /// Indian grouping, for example 2500000 becomes ₹25,00,000.
  static String money(double v) {
    final negative = v < 0;
    final digits = v.abs().round().toString();
    String grouped;
    if (digits.length <= 3) {
      grouped = digits;
    } else {
      final last3 = digits.substring(digits.length - 3);
      var rest = digits.substring(0, digits.length - 3);
      final parts = <String>[];
      while (rest.length > 2) {
        parts.insert(0, rest.substring(rest.length - 2));
        rest = rest.substring(0, rest.length - 2);
      }
      if (rest.isNotEmpty) parts.insert(0, rest);
      grouped = '${parts.join(',')},$last3';
    }
    return '${negative ? '-' : ''}₹$grouped';
  }

  static String number(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(1);

  /// A value in the unit of the goal.
  static String value(PlannerGoalEntity g, double v) => amount(g.targetType, v);

  static String amount(PlannerTargetType type, double v) {
    switch (type) {
      case PlannerTargetType.currency:
      case PlannerTargetType.reduction:
        return money(v);
      case PlannerTargetType.percentage:
        return '${number(v)}%';
      default:
        return number(v);
    }
  }

  static String percent(double progress) => '${(progress * 100).round()}%';

  static String type(PlannerTargetType t) {
    switch (t) {
      case PlannerTargetType.currency:
        return 'Currency';
      case PlannerTargetType.count:
        return 'Count';
      case PlannerTargetType.percentage:
        return 'Percentage';
      case PlannerTargetType.reduction:
        return 'Reduction';
      case PlannerTargetType.yesNo:
        return 'Yes or no';
      case PlannerTargetType.taskCompletion:
        return 'Task completion';
      case PlannerTargetType.frequency:
        return 'Frequency';
    }
  }

  static String category(PlannerGoalCategory c) =>
      '${c.name[0].toUpperCase()}${c.name.substring(1)}';

  static String tracking(PlannerTrackingMode m) =>
      '${m.name[0].toUpperCase()}${m.name.substring(1)}';

  static String source(PlannerGoalSource s) {
    switch (s) {
      case PlannerGoalSource.none:
        return 'None';
      case PlannerGoalSource.dealsReceived:
        return 'Peers deals received';
      case PlannerGoalSource.referralsGiven:
        return 'Peers referrals given';
      case PlannerGoalSource.referralsReceived:
        return 'Peers referrals received';
      case PlannerGoalSource.connections:
        return 'Peers connections';
      case PlannerGoalSource.oneToOnes:
        return 'Peers one-to-one meetings';
      case PlannerGoalSource.tasksCompleted:
        return 'Completed linked tasks';
    }
  }

  static String status(PlannerGoalStatus s) {
    switch (s) {
      case PlannerGoalStatus.onTrack:
        return 'On track';
      case PlannerGoalStatus.atRisk:
        return 'At risk';
      case PlannerGoalStatus.achieved:
        return 'Achieved';
      case PlannerGoalStatus.closed:
        return 'Closed';
    }
  }

  static String filter(PlannerGoalFilter f) {
    switch (f) {
      case PlannerGoalFilter.active:
        return 'Active';
      case PlannerGoalFilter.achieved:
        return 'Achieved';
      case PlannerGoalFilter.all:
        return 'All goals';
    }
  }

  static String audience(PlannerAudience a) {
    switch (a) {
      case PlannerAudience.self:
        return 'Only me';
      case PlannerAudience.family:
        return 'Family';
      case PlannerAudience.friends:
        return 'Friends';
      case PlannerAudience.team:
        return 'Team';
    }
  }

  static String decision(PlannerReviewDecision d) {
    switch (d) {
      case PlannerReviewDecision.keep:
        return 'Keep';
      case PlannerReviewDecision.adjust:
        return 'Adjust';
      case PlannerReviewDecision.close:
        return 'Close';
    }
  }

  static String weekday(int day) => _weekdays[(day - 1).clamp(0, 6)];

  static String minutes(int m) {
    final h = m ~/ 60;
    final hour = h == 0 ? 12 : (h > 12 ? h - 12 : h);
    return '$hour:${(m % 60).toString().padLeft(2, '0')} ${h >= 12 ? 'PM' : 'AM'}';
  }

  static String checkIn(PlannerGoalEntity g) => g.checkInWeekday == null
      ? 'No weekly check-in'
      : 'Every ${weekday(g.checkInWeekday!)} at ${minutes(g.checkInMinutes ?? 540)}';

  /// What counts toward a goal, in plain words.
  static String countRule(PlannerGoalEntity g) {
    if (g.source == PlannerGoalSource.none) return 'Records you add yourself';
    return 'Eligible records from ${source(g.source).toLowerCase()} in this period';
  }
}
