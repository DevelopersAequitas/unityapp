import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../bloc/planner_tasks_bloc.dart';
import '../bloc/planner_tasks_event.dart';
import '../bloc/planner_tasks_state.dart';
import 'planner_empty_state.dart';
import 'planner_filter_strip.dart';
import 'planner_skeleton_list.dart';
import 'planner_task_list.dart';
import 'planner_template_suggestions.dart';
import '../templates/planner_templates.dart';

class PlannerTasksView extends StatelessWidget {
  final ValueChanged<PlannerTaskEntity> onEdit;
  final VoidCallback onCreate;

  const PlannerTasksView({
    super.key,
    required this.onEdit,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<PlannerTasksBloc, PlannerTasksState>(
      listenWhen: (a, b) => b.actionError != null,
      listener: (context, state) =>
          AppSnackBar.showError(context, state.actionError!),
      builder: (context, state) {
        return Column(
          children: [
            PlannerFilterStrip(
              selected: state.filter,
              onSelected: (f) => context.read<PlannerTasksBloc>().add(
                PlannerTasksRequested(filter: f),
              ),
            ),
            Expanded(child: _body(context, state)),
          ],
        );
      },
    );
  }

  Widget _body(BuildContext context, PlannerTasksState state) {
    switch (state.status) {
      case PlannerTasksStatus.initial:
      case PlannerTasksStatus.loading:
        return const PlannerSkeletonList();
      case PlannerTasksStatus.failure:
        return AppErrorView(
          message: state.errorMessage,
          screenName: 'Peers Activity Tasks',
          onRetry: () => context.read<PlannerTasksBloc>().add(
            const PlannerTasksRequested(),
          ),
        );
      case PlannerTasksStatus.success:
        if (state.tasks.isEmpty) {
          return PlannerEmptyState(
            icon: Icons.checklist_outlined,
            message: 'No tasks here yet.',
            actionLabel: 'Add a task',
            onAction: onCreate,
            footer: const PlannerTemplateSuggestions(
              kind: PlannerTemplateKind.task,
            ),
          );
        }
        return PlannerTaskList(state: state, onEdit: onEdit);
    }
  }
}
