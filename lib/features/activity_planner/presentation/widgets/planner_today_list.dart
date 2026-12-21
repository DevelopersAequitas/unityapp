import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_today_entity.dart';
import '../bloc/planner_agenda_cubit.dart';
import '../bloc/planner_today_bloc.dart';
import '../bloc/planner_today_event.dart';
import '../bloc/planner_today_state.dart';
import '../utils/planner_palette.dart';
import 'planner_empty_state.dart';
import 'planner_skeleton_list.dart';
import 'planner_task_actions.dart';
import 'planner_completing_tile.dart';
import 'planner_template_suggestions.dart';
import '../templates/planner_templates.dart';

/// Today as one plain list, with no section titles: late work first, then
/// what is due today, then what is coming this week and the follow-ups. Each
/// task says when it is due, and can be finished, snoozed or moved in place.
class PlannerTodayList extends StatelessWidget {
  final PlannerTodayEntity today;
  final ValueChanged<PlannerTaskEntity> onEdit;
  final VoidCallback onCreate;

  const PlannerTodayList({
    super.key,
    required this.today,
    required this.onEdit,
    required this.onCreate,
  });

  /// Every task once, in the order the member should look at them.
  List<PlannerTaskEntity> _items(PlannerAgendaState agenda) {
    final seen = <Object>{};
    return [
      for (final t in [
        ...today.overdue,
        ...today.allDay,
        ...today.timed,
        ...(today.upcoming ?? agenda.dueThisWeek),
        ...(today.followUps ?? agenda.followUps),
      ])
        if (seen.add(t.id)) t,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerTodayBloc>();
    return BlocListener<PlannerTodayBloc, PlannerTodayState>(
      // A task finished or moved here also changes the week and follow-ups.
      listenWhen: (a, b) => a.isRefreshing && !b.isRefreshing,
      listener: (context, _) => context.read<PlannerAgendaCubit>().load(),
      child: BlocBuilder<PlannerAgendaCubit, PlannerAgendaState>(
        builder: (context, agenda) {
          final items = _items(agenda);
          if (items.isEmpty) {
            if (!today.hasAgenda && !agenda.isLoaded) {
              return const PlannerSkeletonList();
            }
            return PlannerEmptyState(
              icon: Icons.check_circle_outline,
              message: 'You are all caught up. Tap Add to plan something.',
              actionLabel: 'Add a task',
              onAction: onCreate,
              footer: const PlannerTemplateSuggestions(
                kind: PlannerTemplateKind.task,
              ),
            );
          }
          final now = DateTime.now();
          final late = items.where((t) => t.isOverdue(now)).length;
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  late > 0
                      ? '${items.length} to do · $late overdue'
                      : '${items.length} to do',
                  style: AppTypography.bodySmall.copyWith(
                    color: late > 0 ? p.danger : p.textSecondary,
                  ),
                ),
              ),
              for (final task in items)
                PlannerCompletingTile(
                  key: ObjectKey(task),
                  task: task,
                  onTap: () => onEdit(task),
                  actions: PlannerTaskActions(
                    onStatus: (s) =>
                        bloc.add(PlannerTodayTaskStatusChanged(task.id, s)),
                    onSnooze: () => bloc.add(PlannerTodayTaskSnoozed(task.id)),
                    onReschedule: (due, allDay) => bloc.add(
                      PlannerTodayTaskRescheduled(task.id, due, allDay),
                    ),
                  ),
                ),
              const PlannerTemplateSuggestions(kind: PlannerTemplateKind.task),
            ],
          );
        },
      ),
    );
  }
}
