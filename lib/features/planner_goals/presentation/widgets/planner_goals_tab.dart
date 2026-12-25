import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_compact_chips.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../bloc/planner_goals_segment_cubit.dart';
import 'planner_check_ins_view.dart';
import 'planner_goal_targets_view.dart';
import 'package:unity_app/features/planner_vision/domain/entities/roadmap_entities.dart';
import 'package:unity_app/features/planner_vision/presentation/bloc/roadmap_summary_cubit.dart';
import 'package:unity_app/features/planner_vision/presentation/widgets/roadmap/roadmap_card.dart';
import 'package:unity_app/features/planner_vision/presentation/widgets/roadmap/roadmap_panel.dart';

/// Goals tab: My goals, the 10-year roadmap and Check-ins.
class PlannerGoalsTab extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onChanged;

  const PlannerGoalsTab({
    super.key,
    required this.onCreate,
    required this.onChanged,
  });

  static const _labels = {
    PlannerGoalsSegment.targets: 'My goals',
    PlannerGoalsSegment.roadmap: 'Roadmap',
    PlannerGoalsSegment.checkIns: 'Check-ins',
  };

  @override
  Widget build(BuildContext context) {
    final vision = context.read<AppDependencies>().planner.vision;
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => PlannerGoalsSegmentCubit()),
        BlocProvider(
          create: (_) => RoadmapSummaryCubit(
            getRoadmap: vision.getRoadmap,
            updateRoadmap: vision.updateRoadmap,
          )..load(),
        ),
      ],
      child: BlocBuilder<PlannerGoalsSegmentCubit, PlannerGoalsSegment>(
        builder: (context, segment) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: Align(
                alignment: Alignment.centerLeft,
                child: PlannerCompactChips<PlannerGoalsSegment>(
                  options: PlannerGoalsSegment.values,
                  isSelected: (s) => s == segment,
                  label: (s) => _labels[s]!,
                  onTap: context.read<PlannerGoalsSegmentCubit>().select,
                ),
              ),
            ),
            Expanded(child: _content(context, segment)),
          ],
        ),
      ),
    );
  }

  Widget _content(BuildContext context, PlannerGoalsSegment segment) {
    switch (segment) {
      case PlannerGoalsSegment.targets:
        // The card scrolls away with the goals, so it never takes their room.
        return NestedScrollView(
          headerSliverBuilder: (_, _) => [
            SliverToBoxAdapter(
              child: RoadmapCard(
                onOpen: (step) => _openRoadmap(context, step),
                onAll: () => context.read<PlannerGoalsSegmentCubit>().select(
                  PlannerGoalsSegment.roadmap,
                ),
              ),
            ),
          ],
          body: PlannerGoalTargetsView(
            onOpen: (g) => _open(context, g),
            onCreate: onCreate,
          ),
        );
      case PlannerGoalsSegment.roadmap:
        return RoadmapPanel(onOpen: (step) => _openRoadmap(context, step));
      case PlannerGoalsSegment.checkIns:
        return PlannerCheckInsView(
          onAddGoal: () => context.read<PlannerGoalsSegmentCubit>().select(
            PlannerGoalsSegment.targets,
          ),
        );
    }
  }

  /// Goals can be added at the end, so both lists are read again.
  Future<void> _openRoadmap(BuildContext context, RoadmapStep? step) async {
    final summary = context.read<RoadmapSummaryCubit>();
    await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerRoadmap,
      arguments: step,
    );
    if (summary.isClosed) return;
    await summary.load();
    onChanged();
  }

  Future<void> _open(BuildContext context, PlannerGoalEntity goal) async {
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerGoalDetail,
      arguments: goal,
    );
    if (changed == true) onChanged();
  }
}
