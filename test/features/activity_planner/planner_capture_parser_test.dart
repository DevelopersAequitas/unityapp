import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_task_entity.dart';
import 'package:unity_app/features/activity_planner/presentation/capture/planner_capture_models.dart';
import 'package:unity_app/features/activity_planner/presentation/capture/planner_capture_parser.dart';

void main() {
  // A Wednesday morning.
  final now = DateTime(2026, 3, 11, 10);
  PlannerCaptureResult parse(String s) => PlannerCaptureParser.parse(s, now);

  test('a task with a weekday deadline', () {
    final r = parse('Complete Flutter dashboard by Friday.');
    expect(r.type, PlannerCaptureType.task);
    expect(r.isSure, isTrue);
    expect(r.title, 'Complete Flutter dashboard');
    expect(r.when, DateTime(2026, 3, 13));
    expect(r.hasTime, isFalse);
  });

  test('tomorrow is the next calendar day', () {
    final r = parse('Discuss pricing with the client tomorrow');
    expect(r.type, PlannerCaptureType.task);
    expect(r.title, 'Discuss pricing with the client');
    expect(r.when, DateTime(2026, 3, 12));
  });

  test('next Monday skips to the Monday after today', () {
    final r = parse('Prepare project proposal next Monday');
    expect(r.when, DateTime(2026, 3, 16));
    expect(r.title, 'Prepare project proposal');
  });

  test('a time is read with the day', () {
    final r = parse('Send proposal Friday at 3:30pm');
    expect(r.when, DateTime(2026, 3, 13, 15, 30));
    expect(r.hasTime, isTrue);
    expect(r.title, 'Send proposal');
  });

  test('a goal keeps its words and names no date', () {
    final r = parse('My goal is to launch TaskMate marketing this month.');
    expect(r.type, PlannerCaptureType.goal);
    expect(r.title, 'launch TaskMate marketing this month');
    expect(r.when, isNull);
  });

  test('an idea becomes a note', () {
    final r = parse('Remember this idea: AI-powered productivity assistant.');
    expect(r.type, PlannerCaptureType.note);
    expect(r.title, 'AI-powered productivity assistant');
  });

  test('a milestone without a date stays without one', () {
    final r = parse('Milestone: Complete authentication module.');
    expect(r.type, PlannerCaptureType.milestone);
    expect(r.title, 'Complete authentication module');
    expect(r.when, isNull);
  });

  test('a reminder with a time later today', () {
    final r = parse('Remind me to call Ravi at 5pm');
    expect(r.type, PlannerCaptureType.reminder);
    expect(r.title, 'call Ravi');
    expect(r.when, DateTime(2026, 3, 11, 17));
  });

  test('a time already passed rolls to tomorrow', () {
    expect(parse('Remind me to stretch at 8am').when, DateTime(2026, 3, 12, 8));
  });

  test('urgent words set high priority and leave the title clean', () {
    final r = parse('Urgent: pay the vendor invoice tomorrow');
    expect(r.priority, PlannerTaskPriority.high);
    expect(r.title, 'pay the vendor invoice');
  });

  test('plain words with no clue are not sure and default to a note', () {
    final r = parse('Pricing thoughts for the retreat');
    expect(r.type, PlannerCaptureType.note);
    expect(r.isSure, isFalse);
    expect(r.title, 'Pricing thoughts for the retreat');
  });

  test('in N days counts from today', () {
    expect(parse('Renew licence in 10 days').when, DateTime(2026, 3, 21));
  });

  test('empty text gives the empty result', () {
    expect(parse('   ').title, isEmpty);
  });
}
