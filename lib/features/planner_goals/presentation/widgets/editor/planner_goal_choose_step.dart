import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../../domain/entities/planner_goal_presets.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';
import '../../utils/planner_goal_formatters.dart';

/// Step 1: pick a category and a ready-made measure.
class PlannerGoalChooseStep extends StatelessWidget {
  const PlannerGoalChooseStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) => a.preset != b.preset,
      builder: (context, s) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 112),
          children: [
            for (final c in PlannerGoalCategory.values) ...[
              Padding(
                padding: const EdgeInsets.only(top: 8, bottom: 8),
                child: Text(
                  PlannerGoalFormatters.category(c).toUpperCase(),
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: p.textSecondary,
                  ),
                ),
              ),
              for (final preset in PlannerGoalPresets.forCategory(c))
                _tile(context, p, preset, s.preset?.key == preset.key),
            ],
          ],
        );
      },
    );
  }

  Widget _tile(
    BuildContext context,
    PlannerPalette p,
    PlannerGoalPreset preset,
    bool selected,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => context.read<PlannerGoalEditorBloc>().add(
            GoalPresetChosen(preset),
          ),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? p.accent : p.border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    preset.label,
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ),
                Text(
                  PlannerGoalFormatters.type(preset.type),
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
