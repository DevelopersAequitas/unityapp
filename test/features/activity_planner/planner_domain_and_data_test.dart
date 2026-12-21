import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/data/models/planner_task_model.dart';
import 'package:unity_app/features/activity_planner/data/models/planner_task_page_model.dart';
import 'package:unity_app/features/activity_planner/data/models/planner_task_request_model.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/domain/entities/save_planner_task_params.dart';

void main() {
  group('PlannerTaskEntity.isOverdue', () {
    final now = DateTime(2027, 1, 15, 12);

    test('timed open task is overdue once its time has passed', () {
      final t = PlannerTaskEntity(
        id: '1',
        title: 't',
        dueAt: DateTime(2027, 1, 15, 11, 59),
      );
      expect(t.isOverdue(now), isTrue);
    });

    test('timed task later today is not overdue', () {
      final t = PlannerTaskEntity(
        id: '1',
        title: 't',
        dueAt: DateTime(2027, 1, 15, 14),
      );
      expect(t.isOverdue(now), isFalse);
    });

    test('all-day task is overdue only after its day ends', () {
      final today = PlannerTaskEntity(
        id: '1',
        title: 't',
        dueAt: DateTime(2027, 1, 15),
        isAllDay: true,
      );
      final yesterday = PlannerTaskEntity(
        id: '2',
        title: 't',
        dueAt: DateTime(2027, 1, 14),
        isAllDay: true,
      );
      expect(today.isOverdue(now), isFalse);
      expect(yesterday.isOverdue(now), isTrue);
    });

    test('completed, cancelled and undated tasks are never overdue', () {
      final past = DateTime(2027, 1, 1);
      for (final s in [
        PlannerTaskStatus.completed,
        PlannerTaskStatus.cancelled,
      ]) {
        expect(
          PlannerTaskEntity(
            id: '1',
            title: 't',
            dueAt: past,
            status: s,
          ).isOverdue(now),
          isFalse,
        );
      }
      expect(
        const PlannerTaskEntity(id: '1', title: 't').isOverdue(now),
        isFalse,
      );
    });
  });

  group('PlannerTaskModel', () {
    test('parses a timed task and maps enums and people', () {
      final model = PlannerTaskModel.fromJson({
        'id': 'tsk_1',
        'title': 'Send quotation',
        'is_all_day': false,
        'due_at': '2027-01-15T08:30:00Z',
        'priority': 'high',
        'status': 'in_progress',
        'reminder_offsets_minutes': [10, '60'],
        'people': [
          {'id': 'u1', 'name': 'Rajesh Patel', 'company': 'ABC'},
        ],
      });
      final e = model.toEntity();
      expect(e.priority, PlannerTaskPriority.high);
      expect(e.status, PlannerTaskStatus.inProgress);
      expect(e.reminderOffsets, [10, 60]);
      expect(e.people.single.name, 'Rajesh Patel');
      expect(e.dueAt!.toUtc(), DateTime.utc(2027, 1, 15, 8, 30));
    });

    test('all-day task reads due_date as a local calendar day', () {
      final e = PlannerTaskModel.fromJson({
        'id': '1',
        'title': 't',
        'is_all_day': true,
        'due_date': '2027-01-15',
      }).toEntity();
      expect(e.isAllDay, isTrue);
      expect(e.dueAt, DateTime(2027, 1, 15));
    });

    test('unknown or missing values fall back to safe defaults', () {
      final e = PlannerTaskModel.fromJson({'id': '1', 'title': 't'}).toEntity();
      expect(e.priority, PlannerTaskPriority.medium);
      expect(e.status, PlannerTaskStatus.todo);
      expect(e.dueAt, isNull);
    });

    test('page model computes hasMore from total_pages', () {
      final page = PlannerTaskPageModel.fromJson({
        'items': [
          {'id': '1', 'title': 't'},
        ],
        'pagination': {'page': 1, 'total_pages': 3},
      }).toEntity();
      expect(page.items, hasLength(1));
      expect(page.hasMore, isTrue);
    });
  });

  group('PlannerTaskRequestModel', () {
    test('timed task sends due_at in UTC and no due_date', () {
      final json = PlannerTaskRequestModel.toJson(
        SavePlannerTaskParams(
          title: '  Call  ',
          dueAt: DateTime(2027, 1, 15, 14),
          reminderOffsets: const [10],
          personIds: const ['u1'],
        ),
      );
      expect(json['title'], 'Call');
      expect(
        json['due_at'],
        DateTime(2027, 1, 15, 14).toUtc().toIso8601String(),
      );
      expect(json['due_date'], isNull);
      expect(json['reminder_offsets_minutes'], [10]);
      expect(json['person_ids'], ['u1']);
    });

    test('all-day task sends a plain local date and no due_at', () {
      final json = PlannerTaskRequestModel.toJson(
        SavePlannerTaskParams(
          title: 't',
          dueAt: DateTime(2027, 1, 5),
          isAllDay: true,
        ),
      );
      expect(json['due_date'], '2027-01-05');
      expect(json['due_at'], isNull);
    });

    test('blank description is sent as null and in_progress is snake case', () {
      final json = PlannerTaskRequestModel.toJson(
        const SavePlannerTaskParams(
          title: 't',
          description: '   ',
          status: PlannerTaskStatus.inProgress,
        ),
      );
      expect(json['description'], isNull);
      expect(json['status'], 'in_progress');
    });
  });
}
