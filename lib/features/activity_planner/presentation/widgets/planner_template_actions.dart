import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../planner_goals/presentation/bloc/planner_goal_seed.dart';
import '../../../planner_goals/presentation/screens/planner_goal_editor_screen.dart';
import '../../../planner_milestones/presentation/screens/planner_milestone_editor_screen.dart';
import '../templates/planner_templates.dart';
import 'planner_hub_actions.dart';

/// Opens the right editor for a template, already filled in.
class PlannerTemplateActions {
  const PlannerTemplateActions._();

  static Future<void> open(BuildContext context, PlannerTemplate t) async {
    if (!OfflineGuard.check(context, actionName: 'create from a template')) {
      return;
    }
    final (route, args) = switch (t.kind) {
      PlannerTemplateKind.task => (AppRoutes.activityPlannerTaskEditor, t),
      PlannerTemplateKind.note => (AppRoutes.activityPlannerNoteEditor, t),
      PlannerTemplateKind.milestone => (
        AppRoutes.activityPlannerMilestoneEditor,
        PlannerMilestoneEditorArgs(template: t),
      ),
      PlannerTemplateKind.goal => (
        AppRoutes.activityPlannerGoalEditor,
        PlannerGoalEditorArgs(
          seed: PlannerGoalSeed(name: t.title, measureKey: t.measureKey),
        ),
      ),
    };
    final changed = await Navigator.pushNamed(context, route, arguments: args);
    if (changed == true && context.mounted) {
      PlannerHubActions.refreshAll(context);
    }
  }
}
