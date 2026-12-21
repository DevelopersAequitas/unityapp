import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_link_picker_cubit.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/domain/entities/planner_link_option.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_link_picker_sheet.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';
import 'planner_goal_link_loaders.dart';

/// "Link supporting work": tasks, notes and milestones.
class PlannerGoalLinksSection extends StatelessWidget {
  final PlannerGoalLinkLoaders loaders;

  const PlannerGoalLinksSection({super.key, required this.loaders});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) =>
          a.tasks != b.tasks ||
          a.notes != b.notes ||
          a.milestones != b.milestones,
      builder: (context, s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _group(
            context,
            'Tasks',
            PlannerLinkKind.task,
            s.tasks,
            loaders.tasks,
          ),
          _group(
            context,
            'Notes',
            PlannerLinkKind.note,
            s.notes,
            loaders.notes,
          ),
          _group(
            context,
            'Milestones',
            PlannerLinkKind.milestone,
            s.milestones,
            loaders.milestones,
          ),
        ],
      ),
    );
  }

  Widget _group(
    BuildContext context,
    String label,
    PlannerLinkKind kind,
    List<PlannerLinkOption> chosen,
    PlannerLinkLoader loader,
  ) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerGoalEditorBloc>();
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          for (final o in chosen)
            InputChip(
              label: Text(
                o.label,
                style: AppTypography.bodySmall.copyWith(color: p.textPrimary),
              ),
              backgroundColor: p.surface,
              side: BorderSide(color: p.border),
              shape: const StadiumBorder(),
              onDeleted: () => bloc.add(GoalLinkToggled(kind, o)),
            ),
          ActionChip(
            avatar: Icon(Icons.add, size: 20, color: p.accent),
            label: Text(
              'Add ${label.toLowerCase()}',
              style: AppTypography.bodySmall.copyWith(color: p.accent),
            ),
            backgroundColor: p.surface,
            side: BorderSide(color: p.border),
            shape: const StadiumBorder(),
            onPressed: () async {
              final picked = await PlannerLinkPickerSheet.show(
                context,
                title: 'Link $label'.toLowerCase().replaceFirst('l', 'L'),
                emptyMessage: 'Nothing to link yet.',
                loader: loader,
              );
              if (picked != null) bloc.add(GoalLinkToggled(kind, picked));
            },
          ),
        ],
      ),
    );
  }
}
