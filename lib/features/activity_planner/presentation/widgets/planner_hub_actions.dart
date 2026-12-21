import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../planner_calendar/presentation/bloc/planner_calendar_bloc.dart';
import '../../../planner_calendar/presentation/bloc/planner_calendar_event.dart';
import '../../../planner_goals/presentation/bloc/planner_check_ins_bloc.dart';
import '../../../planner_goals/presentation/bloc/planner_goals_bloc.dart';
import '../../../planner_goals/presentation/bloc/planner_goals_event.dart';
import '../../../planner_milestones/domain/entities/planner_milestone_entity.dart';
import '../../../planner_milestones/presentation/bloc/planner_milestones_bloc.dart';
import '../../../planner_milestones/presentation/bloc/planner_milestones_event.dart';
import '../../../planner_milestones/presentation/screens/planner_milestone_editor_screen.dart';
import '../../../planner_notes/domain/entities/planner_note_entity.dart';
import '../../../planner_notes/presentation/bloc/planner_notes_bloc.dart';
import '../../../planner_notes/presentation/bloc/planner_notes_event.dart';
import '../../domain/entities/planner_task_entity.dart';
import 'planner_goal_chooser.dart';
import '../bloc/planner_agenda_cubit.dart';
import '../bloc/planner_meetings_cubit.dart';
import '../bloc/planner_templates_cubit.dart';
import '../bloc/planner_tasks_bloc.dart';
import '../bloc/planner_tasks_event.dart';
import '../bloc/planner_today_bloc.dart';
import '../bloc/planner_today_event.dart';

/// Navigation from the hub to its editors, refreshing what they changed.
class PlannerHubActions {
  const PlannerHubActions._();

  static Future<void> openTask(
    BuildContext context, [
    PlannerTaskEntity? task,
  ]) async {
    if (!OfflineGuard.check(context, actionName: 'edit tasks')) return;
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerTaskEditor,
      arguments: task,
    );
    if (changed == true && context.mounted) refreshAll(context);
  }

  static Future<void> openNote(
    BuildContext context, [
    PlannerNoteEntity? note,
  ]) async {
    if (!OfflineGuard.check(context, actionName: 'edit notes')) return;
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerNoteEditor,
      arguments: note,
    );
    if (changed == true && context.mounted) refreshAll(context);
  }

  static Future<void> editMilestone(
    BuildContext context, [
    PlannerMilestoneEntity? milestone,
  ]) async {
    if (!OfflineGuard.check(context, actionName: 'edit milestones')) return;
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerMilestoneEditor,
      arguments: PlannerMilestoneEditorArgs(milestone: milestone),
    );
    if (changed == true && context.mounted) refreshAll(context);
  }

  static Future<void> openMilestone(
    BuildContext context,
    PlannerMilestoneEntity milestone,
  ) async {
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerMilestoneDetail,
      arguments: milestone,
    );
    if (changed == true && context.mounted) refreshAll(context);
  }

  /// Quick goal and Guided plan both end in the same goal editor.
  static Future<void> openGoalChooser(BuildContext context) async {
    if (!OfflineGuard.check(context, actionName: 'edit goals')) return;
    final changed = await PlannerGoalChooser.open(context);
    if (changed && context.mounted) refreshAll(context);
  }

  /// Search across tasks, notes, goals and milestones together.
  static Future<void> openSearch(BuildContext context) async {
    final changed = await Navigator.pushNamed(context, AppRoutes.plannerSearch);
    if (changed == true && context.mounted) refreshAll(context);
  }

  static Future<void> openCalendarSettings(BuildContext context) async {
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerCalendarSettings,
    );
    if (changed == true && context.mounted) refreshAll(context);
  }

  static void refreshAll(BuildContext context) {
    context.read<PlannerTodayBloc>().add(
      const PlannerTodayRequested(refresh: true),
    );
    context.read<PlannerTasksBloc>().add(
      const PlannerTasksRequested(refresh: true),
    );
    context.read<PlannerNotesBloc>().add(
      const PlannerNotesRequested(refresh: true),
    );
    context.read<PlannerMilestonesBloc>().add(
      const PlannerMilestonesRequested(refresh: true),
    );
    context.read<PlannerGoalsBloc>().add(
      const PlannerGoalsRequested(refresh: true),
    );
    context.read<PlannerCheckInsBloc>().add(
      const PlannerCheckInsRequested(refresh: true),
    );
    context.read<PlannerAgendaCubit>().load();
    context.read<PlannerTemplatesCubit>().load();
    // The calendar shows booked meetings, so it waits for them to load.
    final calendar = context.read<PlannerCalendarBloc>();
    context.read<PlannerMeetingsCubit>().load().whenComplete(
      () => calendar.add(const PlannerCalendarRequested(refresh: true)),
    );
  }
}
