import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_milestone_entity.dart';
import '../../bloc/planner_milestone_detail_bloc.dart';
import '../../bloc/planner_milestone_detail_event.dart';
import '../../planner_milestone_formatters.dart';
import 'planner_milestone_task_add_field.dart';

/// Step 2 of the design: prepare. Finishing every task does not close the
/// milestone, and the screen says so.
class PlannerMilestoneTasks extends StatelessWidget {
  final PlannerMilestoneEntity milestone;
  final bool enabled;

  const PlannerMilestoneTasks({
    super.key,
    required this.milestone,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerMilestoneDetailBloc>();
    final m = milestone;
    final allDone = m.tasks.isNotEmpty && m.doneTasks == m.tasks.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          PlannerMilestoneFormatters.tasks(m),
          style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
        ),
        for (final t in m.tasks)
          InkWell(
            onTap: enabled ? () => bloc.add(MilestoneTaskToggled(t.id)) : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Row(
                children: [
                  Icon(
                    t.isDone
                        ? Icons.check_circle_outline
                        : Icons.circle_outlined,
                    size: 24,
                    color: t.isDone ? p.accent : p.textDisabled,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      t.title,
                      style: AppTypography.bodyLarge.copyWith(
                        color: t.isDone ? p.textDisabled : p.textPrimary,
                        decoration: t.isDone
                            ? TextDecoration.lineThrough
                            : null,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (!m.isAchieved)
          PlannerMilestoneTaskAddField(
            enabled: enabled,
            taskCount: m.tasks.length,
          ),
        if (allDone && !m.isAchieved)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
              'All tasks are done. The milestone stays open until you confirm the outcome.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ),
      ],
    );
  }
}
