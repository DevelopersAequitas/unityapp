import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/planner_milestones/domain/entities/planner_milestone_entity.dart';

PlannerMilestoneEntity milestone({
  required DateTime target,
  DateTime? original,
  PlannerMilestoneStatus status = PlannerMilestoneStatus.open,
  List<PlannerMilestoneTaskEntity> tasks = const [],
}) {
  return PlannerMilestoneEntity(
    id: 'm1',
    title: 'Sign the lease',
    targetDate: target,
    originalTargetDate: original ?? target,
    status: status,
    tasks: tasks,
  );
}

void main() {
  final now = DateTime(2026, 5, 10, 15);

  test('is overdue only after the target day has passed', () {
    expect(milestone(target: DateTime(2026, 5, 9)).isOverdue(now), isTrue);
    expect(milestone(target: DateTime(2026, 5, 10)).isOverdue(now), isFalse);
  });

  test('an achieved milestone is never overdue', () {
    final m = milestone(
      target: DateTime(2026, 1, 1),
      status: PlannerMilestoneStatus.achieved,
    );
    expect(m.isOverdue(now), isFalse);
  });

  test('rescheduling keeps the original target date visible', () {
    final m = milestone(
      target: DateTime(2026, 6, 1),
      original: DateTime(2026, 5, 1),
    );
    expect(m.wasRescheduled, isTrue);
    expect(m.originalTargetDate, DateTime(2026, 5, 1));
  });

  test('finishing every task does not mark the milestone achieved', () {
    final m = milestone(
      target: DateTime(2026, 6, 1),
      tasks: const [
        PlannerMilestoneTaskEntity(id: 't1', title: 'Draft', isDone: true),
        PlannerMilestoneTaskEntity(id: 't2', title: 'Send', isDone: true),
      ],
    );
    expect(m.doneTasks, 2);
    expect(m.isAchieved, isFalse);
  });
}
