import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';

/// One floating primary action per step, named as in the design.
class PlannerGoalEditorFooter extends StatelessWidget {
  const PlannerGoalEditorFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) =>
          a.step != b.step || a.status != b.status || a.preset != b.preset,
      builder: (context, s) {
        final bloc = context.read<PlannerGoalEditorBloc>();
        final label = s.step == 0
            ? (s.preset == null
                  ? 'Choose a measure'
                  : 'Choose ${s.preset!.label.toLowerCase()}')
            : s.step == 1
            ? 'Choose tracking'
            : (s.isEditing ? 'Save goal' : 'Create goal');
        return PlannerFloatingSave(
          label: label,
          isLoading: s.status == PlannerGoalEditorStatus.saving,
          onPressed: s.step == 0 && s.preset == null
              ? null
              : () {
                  if (s.step < 2) {
                    bloc.add(GoalStepRequested(s.step + 1));
                  } else if (OfflineGuard.check(
                    context,
                    actionName: 'save goals',
                  )) {
                    bloc.add(const GoalSubmitted());
                  }
                },
        );
      },
    );
  }
}
