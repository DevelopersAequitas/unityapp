import 'planner_goal_templates.dart';
import 'planner_milestone_templates.dart';
import 'planner_note_templates.dart';
import 'planner_task_templates.dart';
import 'planner_template.dart';

export 'planner_template.dart';

/// Every template, always available. They are built into the app, so they
/// work offline and never change under the member.
class PlannerTemplates {
  const PlannerTemplates._();

  static List<PlannerTemplate> of(PlannerTemplateKind kind) => switch (kind) {
    PlannerTemplateKind.task => plannerTaskTemplates,
    PlannerTemplateKind.note => plannerNoteTemplates,
    PlannerTemplateKind.milestone => plannerMilestoneTemplates,
    PlannerTemplateKind.goal => plannerGoalTemplates,
  };

  static String label(PlannerTemplateKind kind) => switch (kind) {
    PlannerTemplateKind.task => 'Tasks',
    PlannerTemplateKind.note => 'Notes',
    PlannerTemplateKind.milestone => 'Milestones',
    PlannerTemplateKind.goal => 'Goals',
  };

  /// The kind that belongs to a hub tab: Today, Tasks, Calendar, Notes,
  /// Milestones, Goals.
  static PlannerTemplateKind forTab(int tab) => switch (tab) {
    3 => PlannerTemplateKind.note,
    4 => PlannerTemplateKind.milestone,
    5 => PlannerTemplateKind.goal,
    _ => PlannerTemplateKind.task,
  };
}
