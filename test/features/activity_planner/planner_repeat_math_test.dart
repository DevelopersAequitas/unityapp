import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_repeat_math.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_details.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';

void main() {
  // 2027-01-13 is a Wednesday.
  final due = DateTime(2027, 1, 13, 9, 30);

  test('weekly moves the due date to the chosen weekday, keeping the time', () {
    const rule = PlannerRepeatRule(
      frequency: PlannerRepeatFrequency.weekly,
      weekday: DateTime.friday,
    );
    final next = PlannerRepeatMath.align(due, rule);
    expect(next, DateTime(2027, 1, 15, 9, 30));
    expect(PlannerRepeatMath.align(next, rule), next);
  });

  test('week of month counts the 1st to 4th and the last', () {
    expect(PlannerRepeatMath.weekOfMonth(DateTime(2027, 1, 1)), 1);
    expect(PlannerRepeatMath.weekOfMonth(DateTime(2027, 1, 13)), 2);
    expect(PlannerRepeatMath.weekOfMonth(DateTime(2027, 1, 27)), -1);
  });

  test('nth weekday of a month, including the last', () {
    final t = DateTime(2027, 1, 1, 8);
    expect(
      PlannerRepeatMath.nthWeekday(2027, 1, DateTime.friday, 1, t),
      DateTime(2027, 1, 1, 8),
    );
    expect(
      PlannerRepeatMath.nthWeekday(2027, 1, DateTime.friday, -1, t),
      DateTime(2027, 1, 29, 8),
    );
    expect(
      PlannerRepeatMath.nthWeekday(2027, 2, DateTime.monday, 3, t),
      DateTime(2027, 2, 15, 8),
    );
  });

  test('monthly "2nd Friday" moves forward to the next one when passed', () {
    const rule = PlannerRepeatRule(
      frequency: PlannerRepeatFrequency.monthly,
      weekOfMonth: 2,
      weekday: DateTime.friday,
    );
    // 2nd Friday of Jan 2027 is the 8th, already passed on the 13th.
    expect(PlannerRepeatMath.align(due, rule), DateTime(2027, 2, 12, 9, 30));
  });

  test('a hand-picked date makes the rule follow it', () {
    const rule = PlannerRepeatRule(
      frequency: PlannerRepeatFrequency.weekly,
      weekday: DateTime.friday,
    );
    final followed = PlannerRepeatMath.follow(rule, due);
    expect(followed.weekday, isNull);
    expect(PlannerRepeatMath.follow(rule, DateTime(2027, 1, 15)).weekday, 5);
  });

  test('labels read naturally', () {
    final now = DateTime(2027, 1, 1);
    expect(
      PlannerFormatters.repeat(
        const PlannerRepeatRule(
          frequency: PlannerRepeatFrequency.monthly,
          weekOfMonth: -1,
          weekday: DateTime.friday,
        ),
        due,
        now,
      ),
      'Monthly on the last Fri',
    );
    expect(
      PlannerFormatters.repeat(
        const PlannerRepeatRule(frequency: PlannerRepeatFrequency.monthly),
        due,
        now,
      ),
      'Monthly on day 13',
    );
  });
}
