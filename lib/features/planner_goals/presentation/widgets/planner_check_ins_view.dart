import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_empty_state.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../bloc/planner_check_ins_bloc.dart';
import 'planner_check_in_row.dart';

/// Every progress record across goals, newest first.
class PlannerCheckInsView extends StatelessWidget {
  final VoidCallback onAddGoal;

  const PlannerCheckInsView({super.key, required this.onAddGoal});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerCheckInsBloc>();
    return BlocBuilder<PlannerCheckInsBloc, PlannerCheckInsState>(
      builder: (context, s) {
        switch (s.status) {
          case PlannerCheckInsStatus.initial:
          case PlannerCheckInsStatus.loading:
            return const PlannerSkeletonList();
          case PlannerCheckInsStatus.failure:
            return AppErrorView(
              message: s.errorMessage,
              screenName: 'Peers Activity Check-ins',
              onRetry: () => bloc.add(const PlannerCheckInsRequested()),
            );
          case PlannerCheckInsStatus.success:
            if (s.items.isEmpty) {
              return PlannerEmptyState(
                icon: Icons.fact_check_outlined,
                message: 'No check-ins yet. Open a goal to record progress.',
                actionLabel: 'See goals',
                onAction: onAddGoal,
              );
            }
            return RefreshIndicator(
              onRefresh: () async {
                bloc.add(const PlannerCheckInsRequested(refresh: true));
                await bloc.stream.firstWhere((x) => !x.isRefreshing);
              },
              child: NotificationListener<ScrollNotification>(
                onNotification: (n) {
                  if (n.metrics.extentAfter < 200)
                    bloc.add(const PlannerCheckInsLoadMore());
                  return false;
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: s.items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => PlannerCheckInRow(item: s.items[i]),
                ),
              ),
            );
        }
      },
    );
  }
}
