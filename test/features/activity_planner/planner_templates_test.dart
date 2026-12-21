import 'package:flutter_test/flutter_test.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_task_editor_state.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/planner_goals/domain/entities/planner_goal_presets.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_editor_logic.dart';
import 'package:unity_app/features/planner_goals/presentation/bloc/planner_goal_seed.dart';
import 'package:unity_app/features/planner_milestones/presentation/bloc/planner_milestone_editor_state.dart';
import 'package:unity_app/features/planner_notes/domain/entities/planner_note_entity.dart';
import 'package:unity_app/features/planner_notes/presentation/bloc/planner_note_editor_state.dart';

void main() {
  final now = DateTime(2026, 3, 10, 8);

  test('every kind has templates with a title and a hint', () {
    for (final kind in PlannerTemplateKind.values) {
      final all = PlannerTemplates.of(kind);
      expect(all, isNotEmpty);
      for (final t in all) {
        expect(t.kind, kind);
        expect(t.title.trim(), isNotEmpty);
        expect(t.hint.trim(), isNotEmpty);
      }
    }
  });

  test('a timed task template gets a due time and reminders', () {
    final t = PlannerTemplates.of(
      PlannerTemplateKind.task,
    ).firstWhere((t) => t.hour != null && t.reminders.isNotEmpty);
    final s = PlannerTaskEditorState.fromTemplate(t, now);
    expect(s.isEditing, isFalse);
    expect(s.title, t.title);
    expect(s.isAllDay, isFalse);
    expect(s.dueAt, DateTime(2026, 3, 10 + t.inDays, t.hour!));
    expect(s.reminderOffsets, t.reminders);
  });

  test('an all-day task template has no reminders', () {
    final t = PlannerTemplates.of(
      PlannerTemplateKind.task,
    ).firstWhere((t) => t.hour == null);
    final s = PlannerTaskEditorState.fromTemplate(t, now);
    expect(s.isAllDay, isTrue);
    expect(s.reminderOffsets, isEmpty);
  });

  test('a meeting note template picks the meeting layout', () {
    final t = PlannerTemplates.of(
      PlannerTemplateKind.note,
    ).firstWhere((t) => t.isMeeting);
    final s = PlannerNoteEditorState.fromTemplate(t);
    expect(s.template, PlannerNoteTemplate.meeting);
    expect(s.body, t.body);
    expect(s.isEditing, isFalse);
  });

  test('a milestone template is ready to save', () {
    for (final t in PlannerTemplates.of(PlannerTemplateKind.milestone)) {
      final s = PlannerMilestoneEditorState.from(null, template: t);
      expect(s.isEditing, isFalse);
      expect(s.isValid, isTrue);
      expect(s.reminderDays, t.reminders);
    }
  });

  test('every goal template names a real measure and skips the choice', () {
    for (final t in PlannerTemplates.of(PlannerTemplateKind.goal)) {
      final preset = PlannerGoalPresets.byKey(t.measureKey!);
      expect(preset, isNotNull, reason: t.title);
      final s = PlannerGoalEditorStarts.initial(
        now,
        PlannerGoalSeed(name: t.title, measureKey: t.measureKey),
      );
      expect(s.step, 1);
      expect(s.preset, preset);
      expect(s.name, t.title);
    }
  });
}
