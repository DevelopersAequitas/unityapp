import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../bloc/planner_today_bloc.dart';
import '../bloc/planner_today_event.dart';
import '../bloc/planner_today_state.dart';
import 'planner_hub_actions.dart';
import 'planner_skeleton_list.dart';
import 'planner_today_list.dart';

class PlannerTodayView extends StatelessWidget {
  final ValueChanged<PlannerTaskEntity> onEdit;
  final VoidCallback onCreate;

  const PlannerTodayView({
    super.key,
    required this.onEdit,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlannerTodayBloc, PlannerTodayState>(
      listenWhen: (a, b) => b.actionError != null,
      listener: (context, state) =>
          AppSnackBar.showError(context, state.actionError!),
      builder: (context, state) {
        final today = state.today;
        if (state.status == PlannerTodayStatus.failure) {
          return AppErrorView(
            message: state.errorMessage,
            screenName: 'Peers Activity Today',
            onRetry: () => context.read<PlannerTodayBloc>().add(
              const PlannerTodayRequested(),
            ),
          );
        }
        if (today == null) return const PlannerSkeletonList();
        return RefreshIndicator(
          onRefresh: () => _refresh(context),
          child: PlannerTodayList(
            today: today,
            onEdit: onEdit,
            onCreate: onCreate,
          ),
        );
      },
    );
  }

  /// Pulling down refreshes every section the dashboard shows.
  Future<void> _refresh(BuildContext context) async {
    final bloc = context.read<PlannerTodayBloc>();
    PlannerHubActions.refreshAll(context);
    await bloc.stream.firstWhere((s) => !s.isRefreshing);
  }
}
