import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/planner_hub_cubit.dart';
import '../bloc/planner_today_bloc.dart';
import '../bloc/planner_today_state.dart';
import 'planner_hub_actions.dart';

/// When the hub was opened from a task reminder, opens that task as soon as
/// Today has loaded. A task that is not in Today is left to the list.
class PlannerLaunchListener extends StatelessWidget {
  final Widget child;

  const PlannerLaunchListener({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlannerTodayBloc, PlannerTodayState>(
      listenWhen: (a, b) =>
          b.status == PlannerTodayStatus.success &&
          context.read<PlannerHubCubit>().hasLaunchTask,
      listener: (context, state) {
        final id = context.read<PlannerHubCubit>().takeLaunchTask();
        final today = state.today;
        if (id == null || today == null) return;
        for (final t in [...today.overdue, ...today.allDay, ...today.timed]) {
          if (t.id == id) {
            PlannerHubActions.openTask(context, t);
            return;
          }
        }
      },
      child: child,
    );
  }
}
