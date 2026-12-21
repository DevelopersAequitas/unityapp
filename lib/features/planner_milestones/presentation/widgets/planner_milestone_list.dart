import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../bloc/planner_milestones_bloc.dart';
import '../bloc/planner_milestones_event.dart';
import '../bloc/planner_milestones_state.dart';
import 'planner_milestone_tile.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_template_suggestions.dart';

class PlannerMilestoneList extends StatelessWidget {
  final PlannerMilestonesState state;
  final ValueChanged<PlannerMilestoneEntity> onOpen;

  const PlannerMilestoneList({
    super.key,
    required this.state,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerMilestonesBloc>();
    return RefreshIndicator(
      onRefresh: () async {
        bloc.add(const PlannerMilestonesRequested(refresh: true));
        await bloc.stream.firstWhere((s) => !s.isRefreshing);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 200) {
            bloc.add(const PlannerMilestonesLoadMoreRequested());
          }
          return false;
        },
        child: ListView.separated(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: state.items.length + (state.isLoadingMore ? 1 : 0) + 1,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) {
            final end = state.items.length + (state.isLoadingMore ? 1 : 0);
            // After the last item: suggestions for this section.
            if (i == end) {
              return const PlannerTemplateSuggestions(
                kind: PlannerTemplateKind.milestone,
              );
            }
            if (i >= state.items.length) {
              return const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            }
            final m = state.items[i];
            return PlannerMilestoneTile(milestone: m, onTap: () => onOpen(m));
          },
        ),
      ),
    );
  }
}
