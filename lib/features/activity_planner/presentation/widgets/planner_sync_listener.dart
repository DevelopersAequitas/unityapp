import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_today_entity.dart';
import '../bloc/planner_agenda_cubit.dart';
import '../bloc/planner_tasks_bloc.dart';
import '../bloc/planner_tasks_event.dart';
import '../bloc/planner_tasks_state.dart';
import '../bloc/planner_today_bloc.dart';
import '../bloc/planner_today_event.dart';
import '../bloc/planner_today_state.dart';

/// Keeps Today and Tasks showing the same thing. A task finished, snoozed or
/// moved on one of them reloads the other, so nobody has to pull to refresh.
///
/// It also decides who works out the week and the follow-ups on Today: the
/// server, when it sends them, or else the phone.
class PlannerSyncListener extends StatefulWidget {
  final Widget child;

  const PlannerSyncListener({super.key, required this.child});

  @override
  State<PlannerSyncListener> createState() => _PlannerSyncListenerState();
}

class _PlannerSyncListenerState extends State<PlannerSyncListener> {
  @override
  void initState() {
    super.initState();
    // Today may have loaded before this was built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _chooseAgenda(context.read<PlannerTodayBloc>().state.today);
      }
    });
  }

  void _chooseAgenda(PlannerTodayEntity? today) {
    if (today == null) return;
    final agenda = context.read<PlannerAgendaCubit>()
      ..serverCovers(today.hasAgenda);
    if (!today.hasAgenda) agenda.load();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PlannerTodayBloc, PlannerTodayState>(
          listenWhen: (a, b) =>
              b.today != null &&
              (a.today == null || a.today!.hasAgenda != b.today!.hasAgenda),
          listener: (context, state) => _chooseAgenda(state.today),
        ),
        BlocListener<PlannerTodayBloc, PlannerTodayState>(
          listenWhen: (a, b) => a.changes != b.changes,
          listener: (context, _) => context.read<PlannerTasksBloc>().add(
            const PlannerTasksRequested(refresh: true),
          ),
        ),
        BlocListener<PlannerTasksBloc, PlannerTasksState>(
          listenWhen: (a, b) => a.changes != b.changes,
          listener: (context, _) {
            context.read<PlannerTodayBloc>().add(
              const PlannerTodayRequested(refresh: true),
            );
            context.read<PlannerAgendaCubit>().load();
          },
        ),
      ],
      child: widget.child,
    );
  }
}
