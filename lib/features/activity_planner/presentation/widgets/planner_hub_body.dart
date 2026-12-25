import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../planner_calendar/presentation/bloc/planner_calendar_bloc.dart';
import '../../../planner_calendar/presentation/bloc/planner_calendar_state.dart';
import '../../../planner_calendar/presentation/widgets/planner_calendar_open_listener.dart';
import '../../../planner_calendar/presentation/widgets/planner_calendar_view.dart';
import '../../../planner_goals/presentation/widgets/planner_goals_tab.dart';
import '../../../planner_milestones/presentation/widgets/planner_milestones_view.dart';
import '../../../planner_notes/presentation/widgets/planner_notes_view.dart';
import '../utils/planner_hub_tab.dart';
import 'planner_hub_actions.dart';
import 'planner_tasks_view.dart';
import 'planner_today_view.dart';

class PlannerHubBody extends StatelessWidget {
  const PlannerHubBody({super.key});

  @override
  Widget build(BuildContext context) {
    return PlannerCalendarOpenListener(
      tabIndex: PlannerHubTab.calendar.index,
      child: TabBarView(
        // In the order of PlannerHubTab.
        children: [
          PlannerGoalsTab(
            onCreate: () => PlannerHubActions.openGoalChooser(context),
            onChanged: () => PlannerHubActions.refreshAll(context),
          ),
          PlannerTodayView(
            onEdit: (t) => PlannerHubActions.openTask(context, t),
            onCreate: () => PlannerHubActions.openTask(context),
          ),
          PlannerTasksView(
            onEdit: (t) => PlannerHubActions.openTask(context, t),
            onCreate: () => PlannerHubActions.openTask(context),
          ),
          BlocBuilder<PlannerCalendarBloc, PlannerCalendarState>(
            buildWhen: (a, b) => a.isDeviceConnected != b.isDeviceConnected,
            builder: (context, state) => PlannerCalendarView(
              isConnected: state.isDeviceConnected,
              onManage: () => PlannerHubActions.openCalendarSettings(context),
            ),
          ),
          PlannerNotesView(
            onEdit: (n) => PlannerHubActions.openNote(context, n),
            onCreate: () => PlannerHubActions.openNote(context),
          ),
          PlannerMilestonesView(
            onOpen: (m) => PlannerHubActions.openMilestone(context, m),
            onCreate: () => PlannerHubActions.editMilestone(context),
          ),
        ],
      ),
    );
  }
}
