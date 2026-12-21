import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_compact_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_empty_state.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_enums.dart';
import '../bloc/planner_goals_bloc.dart';
import '../bloc/planner_goals_event.dart';
import '../bloc/planner_goals_state.dart';
import '../utils/planner_goal_formatters.dart';
import 'planner_goal_list.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_template_suggestions.dart';

/// The Targets view: every goal as a dashboard card.
class PlannerGoalTargetsView extends StatelessWidget {
  final ValueChanged<PlannerGoalEntity> onOpen;
  final VoidCallback onCreate;

  const PlannerGoalTargetsView({
    super.key,
    required this.onOpen,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlannerGoalsBloc, PlannerGoalsState>(
      listenWhen: (a, b) => b.actionError != null,
      listener: (context, s) => AppSnackBar.showError(context, s.actionError!),
      builder: (context, state) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: PlannerCompactChips<PlannerGoalFilter>(
                options: PlannerGoalFilter.values,
                isSelected: (f) => f == state.filter,
                label: PlannerGoalFormatters.filter,
                onTap: (f) => context.read<PlannerGoalsBloc>().add(
                  PlannerGoalsRequested(filter: f),
                ),
              ),
            ),
          ),
          Expanded(child: _body(context, state)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, PlannerGoalsState state) {
    switch (state.status) {
      case PlannerGoalsStatus.initial:
      case PlannerGoalsStatus.loading:
        return const PlannerSkeletonList();
      case PlannerGoalsStatus.failure:
        return AppErrorView(
          message: state.errorMessage,
          screenName: 'Peers Activity Goals',
          onRetry: () => context.read<PlannerGoalsBloc>().add(
            const PlannerGoalsRequested(),
          ),
        );
      case PlannerGoalsStatus.success:
        if (state.goals.isEmpty) {
          return PlannerEmptyState(
            icon: Icons.track_changes_outlined,
            message: state.filter == PlannerGoalFilter.achieved
                ? 'Achieved goals appear here.'
                : 'No goals yet. Set a measurable target for this period.',
            actionLabel: 'Add a goal',
            onAction: onCreate,
            footer: const PlannerTemplateSuggestions(
              kind: PlannerTemplateKind.goal,
            ),
          );
        }
        return PlannerGoalList(state: state, onOpen: onOpen);
    }
  }
}
