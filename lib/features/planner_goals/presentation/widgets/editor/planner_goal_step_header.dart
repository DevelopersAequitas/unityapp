import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';

/// "01 Choose a goal / 02 Define target / 03 Track progress".
class PlannerGoalStepHeader extends StatelessWidget {
  const PlannerGoalStepHeader({super.key});

  static const _titles = ['Choose a goal', 'Define target', 'Track progress'];

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) => a.step != b.step,
      builder: (context, s) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          border: Border(bottom: BorderSide(color: p.border)),
        ),
        child: Row(
          children: [
            for (var i = 0; i < _titles.length; i++)
              Expanded(
                child: InkWell(
                  onTap: () => context.read<PlannerGoalEditorBloc>().add(
                    GoalStepRequested(i),
                  ),
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(
                          color: i == s.step ? p.accent : p.surface,
                          width: 2,
                        ),
                      ),
                    ),
                    child: Text(
                      '0${i + 1} ${_titles[i]}',
                      textAlign: TextAlign.center,
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w500,
                        color: i == s.step ? p.accent : p.textSecondary,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
