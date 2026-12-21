import 'planner_task_details.dart';

/// Date arithmetic that keeps a repeat rule and the due date in step.
class PlannerRepeatMath {
  const PlannerRepeatMath._();

  static int daysIn(int year, int month) => DateTime(year, month + 1, 0).day;

  /// 1 to 4 for the nth weekday of the month, or -1 when it is the last one.
  static int weekOfMonth(DateTime d) {
    if (d.day + 7 > daysIn(d.year, d.month)) return -1;
    return ((d.day - 1) ~/ 7) + 1;
  }

  /// The [n]th [weekday] of the month ([n] = -1 for the last one).
  static DateTime nthWeekday(
    int year,
    int month,
    int weekday,
    int n,
    DateTime time,
  ) {
    late int day;
    if (n == -1) {
      final last = DateTime(year, month, daysIn(year, month));
      day = last.day - ((last.weekday - weekday) % 7);
    } else {
      final first = DateTime(year, month, 1);
      day = 1 + ((weekday - first.weekday) % 7) + (n - 1) * 7;
    }
    return DateTime(year, month, day, time.hour, time.minute);
  }

  /// The first date on or after [due] that matches the rule, keeping the time.
  static DateTime align(DateTime due, PlannerRepeatRule rule) {
    switch (rule.frequency) {
      case PlannerRepeatFrequency.weekly:
        final wd = rule.weekday ?? due.weekday;
        return due.add(Duration(days: (wd - due.weekday) % 7));
      case PlannerRepeatFrequency.monthly:
        final n = rule.weekOfMonth;
        if (n == null) return due;
        final wd = rule.weekday ?? due.weekday;
        var d = nthWeekday(due.year, due.month, wd, n, due);
        if (d.isBefore(DateTime(due.year, due.month, due.day))) {
          d = nthWeekday(due.year, due.month + 1, wd, n, due);
        }
        return d;
      default:
        return due;
    }
  }

  /// Drops weekday and week choices that no longer fit a new due date, so
  /// the rule follows a date the member picks by hand.
  static PlannerRepeatRule follow(PlannerRepeatRule rule, DateTime due) {
    final wd = rule.weekday;
    final week = rule.weekOfMonth;
    final fits =
        (wd == null || wd == due.weekday) &&
        (week == null || week == weekOfMonth(due));
    if (fits) return rule;
    return rule.copyWith(
      weekday: () => null,
      weekOfMonth: () => rule.frequency == PlannerRepeatFrequency.monthly
          ? (week == null ? null : weekOfMonth(due))
          : null,
    );
  }
}
