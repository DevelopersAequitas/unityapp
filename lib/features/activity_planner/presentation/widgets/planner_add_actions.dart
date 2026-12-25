import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../bloc/planner_templates_cubit.dart';
import '../templates/planner_template.dart';
import '../utils/planner_hub_tab.dart';
import 'planner_add_choices.dart';
import 'planner_add_sheet.dart';
import 'planner_capture_actions.dart';
import 'planner_hub_actions.dart';
import 'planner_meeting_actions.dart';
import 'planner_template_actions.dart';

/// The Add button's flow. Tasks, Notes, Milestones and Goals open their own
/// form at once. Today and Calendar open the Add sheet, where the member
/// writes a line or picks what to add.
class PlannerAddActions {
  const PlannerAddActions._();

  static Future<void> start(BuildContext context) {
    final index = DefaultTabController.of(context).index;
    return switch (PlannerHubTab.values[index]) {
      PlannerHubTab.tasks => PlannerHubActions.openTask(context),
      PlannerHubTab.notes => PlannerHubActions.openNote(context),
      PlannerHubTab.milestones => PlannerHubActions.editMilestone(context),
      PlannerHubTab.goals => PlannerHubActions.openGoalChooser(context),
      PlannerHubTab.today || PlannerHubTab.calendar => _chooseAndAdd(context),
    };
  }

  static Future<void> _chooseAndAdd(BuildContext context) async {
    final result = await PlannerAddSheet.show(
      context,
      templates: context.read<PlannerTemplatesCubit>().state.of(
        PlannerTemplateKind.task,
      ),
    );
    if (result == null || !context.mounted) return;
    final template = result.template;
    if (template != null) return PlannerTemplateActions.open(context, template);
    final kind = result.kind;
    if (kind == null) {
      await PlannerCaptureActions.open(
        context,
        initialText: result.text,
        onChanged: () => PlannerHubActions.refreshAll(context),
      );
      return;
    }
    return switch (kind) {
      PlannerAddKind.task => PlannerHubActions.openTask(context),
      PlannerAddKind.note => PlannerHubActions.openNote(context),
      PlannerAddKind.meeting => PlannerMeetingActions.schedule(context),
      PlannerAddKind.record => _record(context),
      PlannerAddKind.goal => PlannerHubActions.openGoalChooser(context),
      PlannerAddKind.milestone => PlannerHubActions.editMilestone(context),
    };
  }

  static Future<void> _record(BuildContext context) async {
    await Navigator.pushNamed(context, AppRoutes.recordMeeting);
    if (context.mounted) PlannerHubActions.refreshAll(context);
  }
}
