import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';
import '../bloc/planner_tasks_bloc.dart';
import '../bloc/planner_tasks_event.dart';
import '../bloc/planner_tasks_state.dart';
import 'planner_task_actions.dart';
import 'planner_template_suggestions.dart';
import '../templates/planner_templates.dart';
import 'planner_completing_tile.dart';

class PlannerTaskList extends StatelessWidget {
  final PlannerTasksState state;
  final ValueChanged<PlannerTaskEntity> onEdit;

  const PlannerTaskList({super.key, required this.state, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerTasksBloc>();
    return RefreshIndicator(
      onRefresh: () async {
        bloc.add(const PlannerTasksRequested(refresh: true));
        await bloc.stream.firstWhere((s) => !s.isRefreshing);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.extentAfter < 200) {
            bloc.add(const PlannerTasksLoadMoreRequested());
          }
          return false;
        },
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
          itemCount: state.tasks.length + (state.isLoadingMore ? 1 : 0) + 1,
          itemBuilder: (context, i) {
            final end = state.tasks.length + (state.isLoadingMore ? 1 : 0);
            // After the last item: suggestions for this section.
            if (i == end) {
              return const PlannerTemplateSuggestions(
                kind: PlannerTemplateKind.task,
              );
            }
            if (i >= state.tasks.length) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            }
            final task = state.tasks[i];
            return PlannerCompletingTile(
              key: ObjectKey(task),
              task: task,
              leavesWhenDone: state.filter == PlannerTaskFilter.open,
              onTap: () => onEdit(task),
              actions: PlannerTaskActions(
                onStatus: (s) => bloc.add(PlannerTaskStatusChanged(task.id, s)),
                onSnooze: () => bloc.add(PlannerTaskSnoozed(task.id)),
                onReschedule: (due, allDay) =>
                    bloc.add(PlannerTaskRescheduled(task.id, due, allDay)),
                onDelete: () => bloc.add(PlannerTaskDeleted(task.id)),
              ),
            );
          },
        ),
      ),
    );
  }
}
