import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_compact_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_empty_state.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../../domain/entities/planner_milestone_page_entity.dart';
import '../bloc/planner_milestones_bloc.dart';
import '../bloc/planner_milestones_event.dart';
import '../bloc/planner_milestones_state.dart';
import '../planner_milestone_formatters.dart';
import 'planner_milestone_list.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_templates.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_template_suggestions.dart';

class PlannerMilestonesView extends StatelessWidget {
  final ValueChanged<PlannerMilestoneEntity> onOpen;
  final VoidCallback onCreate;

  const PlannerMilestonesView({
    super.key,
    required this.onOpen,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlannerMilestonesBloc, PlannerMilestonesState>(
      listenWhen: (a, b) => b.actionError != null,
      listener: (context, s) => AppSnackBar.showError(context, s.actionError!),
      builder: (context, state) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: PlannerCompactChips<PlannerMilestoneView>(
                options: PlannerMilestoneView.values,
                isSelected: (v) => v == state.view,
                label: PlannerMilestoneFormatters.view,
                onTap: (v) => context.read<PlannerMilestonesBloc>().add(
                  PlannerMilestonesRequested(view: v),
                ),
              ),
            ),
          ),
          Expanded(child: _body(context, state)),
        ],
      ),
    );
  }

  Widget _body(BuildContext context, PlannerMilestonesState state) {
    switch (state.status) {
      case PlannerMilestonesStatus.initial:
      case PlannerMilestonesStatus.loading:
        return const PlannerSkeletonList();
      case PlannerMilestonesStatus.failure:
        return AppErrorView(
          message: state.errorMessage,
          screenName: 'Peers Activity Milestones',
          onRetry: () => context.read<PlannerMilestonesBloc>().add(
            const PlannerMilestonesRequested(),
          ),
        );
      case PlannerMilestonesStatus.success:
        if (state.items.isEmpty) {
          return PlannerEmptyState(
            icon: Icons.flag_outlined,
            message: PlannerMilestoneFormatters.emptyMessage(state.view),
            actionLabel: 'Add a milestone',
            onAction: onCreate,
            footer: const PlannerTemplateSuggestions(
              kind: PlannerTemplateKind.milestone,
            ),
          );
        }
        return PlannerMilestoneList(state: state, onOpen: onOpen);
    }
  }
}
