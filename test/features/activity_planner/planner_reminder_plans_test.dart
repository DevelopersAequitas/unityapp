import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/domain/services/planner_reminder_plans.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_hub_tab.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_launch_target.dart';
import 'package:unity_app/features/activity_planner/domain/services/planner_reminder_scheduler.dart';

void main() {
  final now = DateTime(2027, 1, 10, 8);

  PlannerTaskEntity task({
    DateTime? due,
    bool allDay = false,
    List<int> offsets = const [0, 10, 60],
    PlannerTaskStatus status = PlannerTaskStatus.todo,
  }) => PlannerTaskEntity(
    id: 't1',
    title: 'Call Rajesh',
    dueAt: due,
    isAllDay: allDay,
    reminderOffsets: offsets,
    status: status,
  );

  test('timed task alerts at due minus each offset, earliest first', () {
    final slots = PlannerReminderPlans.forTask(
      task(due: DateTime(2027, 1, 10, 15)),
      now,
    );
    expect(slots.map((s) => s.at), [
      DateTime(2027, 1, 10, 14),
      DateTime(2027, 1, 10, 14, 50),
      DateTime(2027, 1, 10, 15),
    ]);
    expect(slots.first.body, 'Due in 1 hour');
    expect(slots.last.body, 'Due now');
  });

  test('moments already past are dropped', () {
    final slots = PlannerReminderPlans.forTask(
      task(due: DateTime(2027, 1, 10, 8, 5)),
      now,
    );
    expect(slots.map((s) => s.body), ['Due now']);
  });

  test('all-day task alerts at 9 AM on its day', () {
    final slots = PlannerReminderPlans.forTask(
      task(due: DateTime(2027, 1, 12), allDay: true, offsets: [0, 1440]),
      now,
    );
    expect(slots.map((s) => s.at), [
      DateTime(2027, 1, 11, 9),
      DateTime(2027, 1, 12, 9),
    ]);
    expect(slots.first.body, 'Due in 1 day');
  });

  test('no due date, completed or cancelled give no alerts', () {
    expect(PlannerReminderPlans.forTask(task(), now), isEmpty);
    for (final s in [
      PlannerTaskStatus.completed,
      PlannerTaskStatus.cancelled,
    ]) {
      expect(
        PlannerReminderPlans.forTask(
          task(due: DateTime(2027, 1, 11), status: s),
          now,
        ),
        isEmpty,
      );
    }
  });

  test('a tap payload maps to the right tab and id', () {
    final t = PlannerLaunchTarget.fromPayload({
      'type': 'planner_milestone_reminder',
      'milestone_id': 'm9',
    });
    expect(t!.kind, PlannerReminderKind.milestone);
    expect(t.id, 'm9');
    expect(t.tabIndex, PlannerHubTab.milestones.index);
    expect(PlannerLaunchTarget.fromPayload({'type': 'chat'}), isNull);
  });
}
