import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_milestone_editor_bloc.dart';
import '../../bloc/planner_milestone_editor_state.dart';
import 'planner_milestone_editor_footer.dart';

/// Shown at the end of the form only when editing.
class PlannerMilestoneDeleteButton extends StatelessWidget {
  const PlannerMilestoneDeleteButton({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerMilestoneEditorBloc, PlannerMilestoneEditorState>(
      buildWhen: (a, b) => a.isEditing != b.isEditing,
      builder: (context, s) => s.isEditing
          ? TextButton(
              onPressed: () =>
                  PlannerMilestoneEditorFooter.confirmDelete(context),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                'Delete milestone',
                style: AppTypography.bodyLarge.copyWith(color: p.danger),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
