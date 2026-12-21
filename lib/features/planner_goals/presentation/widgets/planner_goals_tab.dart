import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_compact_chips.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../bloc/planner_goals_segment_cubit.dart';
import 'planner_check_ins_view.dart';
import 'planner_goal_targets_view.dart';
import 'planner_vision_entry_panel.dart';

/// Goals tab: Targets, Vision board and Check-ins.
class PlannerGoalsTab extends StatelessWidget {
  final VoidCallback onCreate;
  final VoidCallback onChanged;

  const PlannerGoalsTab({
    super.key,
    required this.onCreate,
    required this.onChanged,
  });

  static const _labels = {
    PlannerGoalsSegment.targets: 'Targets',
    PlannerGoalsSegment.visionBoard: 'Vision board',
    PlannerGoalsSegment.checkIns: 'Check-ins',
  };

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PlannerGoalsSegmentCubit(),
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
        return PlannerGoalTargetsView(
          onOpen: (g) => _open(context, g),
          onCreate: onCreate,
        );
      case PlannerGoalsSegment.visionBoard:
        return const PlannerVisionEntryPanel();
      case PlannerGoalsSegment.checkIns:
        return PlannerCheckInsView(
          onAddGoal: () => context.read<PlannerGoalsSegmentCubit>().select(
            PlannerGoalsSegment.targets,
          ),
        );
    }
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
