import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/planner_goal_entity.dart';
import '../bloc/planner_goals_bloc.dart';
import '../bloc/planner_goals_event.dart';
import '../bloc/planner_goals_state.dart';
import 'planner_goal_card.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_template_suggestions.dart';

class PlannerGoalList extends StatelessWidget {
  final PlannerGoalsState state;
  final ValueChanged<PlannerGoalEntity> onOpen;

  const PlannerGoalList({super.key, required this.state, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerGoalsBloc>();
    return RefreshIndicator(
      onRefresh: () async {
        bloc.add(const PlannerGoalsRequested(refresh: true));
        await bloc.stream.firstWhere((s) => !s.isRefreshing);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 200) {
            bloc.add(const PlannerGoalsLoadMoreRequested());
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: state.goals.length + (state.isLoadingMore ? 1 : 0) + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final end = state.goals.length + (state.isLoadingMore ? 1 : 0);
            // After the last item: suggestions for this section.
            if (i == end) {
              return const PlannerTemplateSuggestions(
                kind: PlannerTemplateKind.goal,
              );
            }
            if (i >= state.goals.length) {
              return const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final g = state.goals[i];
            return PlannerGoalCard(goal: g, onTap: () => onOpen(g));
          },
        ),
      ),
    );
  }
}
