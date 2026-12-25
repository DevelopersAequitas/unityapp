import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../planner_calendar/presentation/bloc/planner_calendar_bloc.dart';
import '../../../planner_calendar/presentation/bloc/planner_calendar_event.dart';
import '../../../planner_goals/presentation/bloc/planner_check_ins_bloc.dart';
import '../../../planner_goals/presentation/bloc/planner_goals_bloc.dart';
import '../../../planner_goals/presentation/bloc/planner_goals_event.dart';
import '../../../planner_milestones/presentation/bloc/planner_milestones_bloc.dart';
import '../../../planner_milestones/presentation/bloc/planner_milestones_event.dart';
import '../../../planner_notes/presentation/bloc/planner_notes_bloc.dart';
import '../../../planner_notes/presentation/bloc/planner_notes_event.dart';
import '../bloc/planner_agenda_cubit.dart';
import '../bloc/planner_meetings_cubit.dart';
import '../bloc/planner_templates_cubit.dart';
import '../bloc/planner_tasks_bloc.dart';
import '../bloc/planner_tasks_event.dart';
import '../bloc/planner_today_bloc.dart';
import '../bloc/planner_today_event.dart';
import '../utils/planner_palette.dart';
import '../bloc/planner_hub_cubit.dart';
import '../../domain/services/planner_reminder_scheduler.dart';
import '../utils/planner_hub_tab.dart';
import '../utils/planner_launch_target.dart';
import '../widgets/planner_launch_listener.dart';
import '../widgets/planner_sync_listener.dart';
import '../widgets/planner_hub_actions.dart';
import '../widgets/planner_hub_body.dart';
import '../widgets/planner_add_button.dart';
import '../widgets/planner_tab_bar.dart';

/// Peers Activity hub: Goals, Today, Tasks, Calendar, Notes and Milestones.
/// Goals opens first.
class ActivityPlannerScreen extends StatelessWidget {
  /// Set when the hub is opened from a reminder.
  final PlannerLaunchTarget? target;

  /// The tab to open on when there is no [target].
  final PlannerHubTab tab;

  const ActivityPlannerScreen({
    super.key,
    this.target,
    this.tab = PlannerHubTab.goals,
  });

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => PlannerTodayBloc(
            getToday: deps.getToday,
            updateTaskStatus: deps.updateTaskStatus,
            snoozeTask: deps.snoozeTask,
            rescheduleTask: deps.rescheduleTask,
          )..add(const PlannerTodayRequested()),
        ),
        BlocProvider(
          create: (_) => PlannerTasksBloc(
            getTasks: deps.getTasks,
            updateTaskStatus: deps.updateTaskStatus,
            deleteTask: deps.deleteTask,
            createTask: deps.createTask,
            snoozeTask: deps.snoozeTask,
            rescheduleTask: deps.rescheduleTask,
          )..add(const PlannerTasksRequested()),
        ),
        BlocProvider(
          create: (_) =>
              PlannerNotesBloc(getNotes: deps.notes.getNotes)
                ..add(const PlannerNotesRequested()),
        ),
        BlocProvider(
          create: (_) => PlannerMilestonesBloc(
            getMilestones: deps.milestones.getMilestones,
          )..add(const PlannerMilestonesRequested()),
        ),
        BlocProvider(
          create: (_) =>
              PlannerGoalsBloc(getGoals: deps.goals.getGoals)
                ..add(const PlannerGoalsRequested()),
        ),
        BlocProvider(
          create: (_) =>
              PlannerCheckInsBloc(getCheckIns: deps.goals.getCheckIns)
                ..add(const PlannerCheckInsRequested()),
        ),
        BlocProvider(
          create: (_) => PlannerMeetingsCubit(
            inbox: context.read(),
            sent: context.read(),
            history: context.read(),
          )..load(),
        ),
        BlocProvider(
          create: (_) => PlannerAgendaCubit(getTasks: deps.getTasks),
        ),
        BlocProvider(
          create: (_) =>
              PlannerTemplatesCubit(getTemplates: deps.getTemplates)..load(),
        ),
        BlocProvider(
          create: (ctx) => PlannerCalendarBloc(
            getEvents: deps.calendar.getEvents,
            getConnection: deps.calendar.getConnection,
            connectOnFirstOpen: deps.calendar.connectOnFirstOpen,
            getMeetings: ctx.read<PlannerMeetingsCubit>().eventsBetween,
          )..add(const PlannerCalendarRequested()),
        ),
      ],
      child: _PlannerHub(target: target, tab: tab),
    );
  }
}

class _PlannerHub extends StatelessWidget {
  final PlannerLaunchTarget? target;

  final PlannerHubTab tab;

  const _PlannerHub({required this.target, required this.tab});

  String? get _taskId =>
      target?.kind == PlannerReminderKind.task ? target!.id : null;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => PlannerHubCubit(launchTaskId: _taskId),
      child: DefaultTabController(
        length: PlannerHubTab.values.length,
        initialIndex: target?.tabIndex ?? tab.index,
        child: Scaffold(
          backgroundColor: p.background,
          // The app's common bar, like every other screen. The tabs sit in it.
          appBar: AppCommonBar(
            title: 'Peers Activity',
            showBack: true,
            showSearch: true,
            onSearchTap: () => PlannerHubActions.openSearch(context),
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(PlannerTabBar.height),
              child: PlannerTabBar(),
            ),
          ),
          floatingActionButton: const PlannerAddButton(),
          body: const PlannerSyncListener(
            child: PlannerLaunchListener(
              child: ResponsiveContainer(
                maxWidth: 640,
                child: PlannerHubBody(),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
