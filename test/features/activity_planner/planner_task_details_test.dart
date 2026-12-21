import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/data/models/planner_task_model.dart';
import 'package:unity_app/features/activity_planner/data/models/planner_task_request_model.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_link_option.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_details.dart';
import 'package:unity_app/features/activity_planner/domain/entities/save_planner_task_params.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';

void main() {
  test('model reads subtasks, repeat, tags, goal and attachments', () {
    final task = PlannerTaskModel.fromJson({
      'id': 't1',
      'title': 'Send quotation',
      'subtasks': [
        {'id': 's1', 'title': 'Draft', 'is_done': true},
        {'id': 's2', 'title': 'Check pricing', 'is_done': false},
      ],
      'repeat': {'frequency': 'weekly', 'interval': 2, 'ends_on': '2027-02-12'},
      'tags': ['Sales'],
      'link_url': 'https://example.com/p',
      'goal': {'id': 'g1', 'name': 'Q1 revenue'},
      'milestone': {'id': 'm1', 'title': 'Contract signed'},
      'attachments': [
        {'url': 'https://f/q.pdf', 'name': 'Quote.pdf'},
      ],
    }).toEntity();
    final d = task.details;
    expect(d.doneSubtasks, 1);
    expect(d.repeat?.interval, 2);
    expect(d.repeat?.endsOn, DateTime(2027, 2, 12));
    expect(d.goal?.label, 'Q1 revenue');
    expect(d.milestone?.label, 'Contract signed');
    expect(d.attachments.single.name, 'Quote.pdf');
  });

  test('a task with no details has empty details and a safe repeat', () {
    final d = PlannerTaskModel.fromJson({
      'id': 'x',
      'title': 'T',
    }).toEntity().details;
    expect(d.isEmpty, isTrue);
    expect(d.repeat, isNull);
  });

  test('request carries details and the repeat scope', () {
    final body = PlannerTaskRequestModel.toJson(
      const SavePlannerTaskParams(
        title: 'T',
        scope: PlannerRepeatScope.future,
        details: PlannerTaskDetails(
          subtasks: [PlannerSubtask(id: 's1', title: 'Draft', isDone: true)],
          repeat: PlannerRepeatRule(frequency: PlannerRepeatFrequency.monthly),
          goal: PlannerLinkOption(id: 'g1', label: 'Goal'),
          linkUrl: '  ',
        ),
      ),
    );
    expect(body['apply_to'], 'future');
    expect(body['goal_id'], 'g1');
    expect(body['link_url'], isNull);
    expect((body['repeat'] as Map)['frequency'], 'monthly');
    expect((body['subtasks'] as List).single, {
      'id': 's1',
      'title': 'Draft',
      'is_done': true,
    });
  });

  test('reschedule body keeps all-day tasks as plain dates', () {
    final body = PlannerTaskRequestModel.reschedule(
      DateTime(2027, 1, 20),
      true,
    );
    expect(body['due_date'], '2027-01-20');
    expect(body['due_at'], isNull);
  });

  test('repeat label reads naturally', () {
    final now = DateTime(2027, 1, 1);
    final friday = DateTime(2027, 1, 15);
    expect(
      PlannerFormatters.repeat(
        PlannerRepeatRule(
          frequency: PlannerRepeatFrequency.weekly,
          endsOn: DateTime(2027, 2, 12),
        ),
        friday,
        now,
      ),
      'Weekly on Fri · Ends Fri, 12 Feb',
    );
    expect(
      PlannerFormatters.repeat(
        const PlannerRepeatRule(
          frequency: PlannerRepeatFrequency.daily,
          interval: 3,
        ),
        friday,
        now,
      ),
      'Every 3 days',
    );
  });
}
