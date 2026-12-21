import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_palette.dart';

/// One switch that marks a task as a follow-up, so it shows under follow-ups
/// on Today even when it has no date.
class PlannerFollowUpSwitch extends StatelessWidget {
  const PlannerFollowUpSwitch({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.isFollowUp != b.isFollowUp,
      builder: (context, s) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        minTileHeight: 48,
        activeTrackColor: p.accent,
        value: s.isFollowUp,
        onChanged: (v) => context.read<PlannerTaskEditorBloc>().add(
          PlannerEditorFollowUpChanged(v),
        ),
        title: Text(
          'Follow-up',
          style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
        ),
        subtitle: Text(
          'Keep it in the follow-ups on Today.',
          style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
        ),
      ),
    );
  }
}
