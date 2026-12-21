import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/di/app_dependencies.dart';
import '../../../domain/entities/planner_link_option.dart';
import '../planner_link_picker_sheet.dart';
import '../../bloc/planner_link_picker_cubit.dart';
import '../../utils/planner_palette.dart';
import 'planner_details_scope.dart';
import 'planner_field_label.dart';
import 'planner_picker_button.dart';

/// Links the task to one goal and one milestone.
class PlannerRelatedSection extends StatelessWidget {
  const PlannerRelatedSection({super.key});

  @override
  Widget build(BuildContext context) {
    final planner = context.read<AppDependencies>().planner;
    return PlannerDetailsScope(
      changed: (a, b) => a.goal != b.goal || a.milestone != b.milestone,
      builder: (context, d, update) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PlannerFieldLabel('Goal'),
          _picker(
            context,
            'Link a goal',
            Icons.track_changes_outlined,
            d.goal,
            planner.goalOptions,
            'Link a goal',
            'No goals yet.',
            (o) => update(d.copyWith(goal: () => o)),
          ),
          const PlannerFieldLabel('Milestone'),
          _picker(
            context,
            'Link a milestone',
            Icons.flag_outlined,
            d.milestone,
            planner.milestoneOptions,
            'Link a milestone',
            'No milestones yet.',
            (o) => update(d.copyWith(milestone: () => o)),
          ),
        ],
      ),
    );
  }

  Widget _picker(
    BuildContext context,
    String empty,
    IconData icon,
    PlannerLinkOption? current,
    PlannerLinkLoader loader,
    String title,
    String emptyMessage,
    ValueChanged<PlannerLinkOption?> onChanged,
  ) {
    final p = PlannerPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: PlannerPickerButton(
            icon: icon,
            text: current?.label ?? empty,
            onTap: () async {
              final picked = await PlannerLinkPickerSheet.show(
                context,
                title: title,
                emptyMessage: emptyMessage,
                loader: loader,
              );
              if (picked != null) onChanged(picked);
            },
          ),
        ),
        if (current != null)
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: 'Remove link',
            icon: Icon(Icons.close, size: 20, color: p.textSecondary),
            onPressed: () => onChanged(null),
          ),
      ],
    );
  }
}
