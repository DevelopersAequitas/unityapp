import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import '../../../../core/theme/app_color.dart';

import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../bloc/planner_goal_editor_bloc.dart';
import '../bloc/planner_goal_editor_state.dart';
import '../widgets/editor/planner_goal_choose_step.dart';
import '../widgets/editor/planner_goal_define_step.dart';
import '../widgets/editor/planner_goal_editor_footer.dart';
import '../widgets/editor/planner_goal_link_loaders.dart';
import '../widgets/editor/planner_goal_step_header.dart';
import '../widgets/editor/planner_goal_track_step.dart';

/// Arguments: an existing goal to edit, or a seed from a guided-plan priority.
class PlannerGoalEditorArgs {
  final PlannerGoalEntity? goal;
  final PlannerGoalSeed seed;

  const PlannerGoalEditorArgs({this.goal, this.seed = const PlannerGoalSeed()});
}

/// Pops with `true` when a goal was created or changed.
class PlannerGoalEditorScreen extends StatelessWidget {
  final PlannerGoalEditorArgs args;

  const PlannerGoalEditorScreen({
    super.key,
    this.args = const PlannerGoalEditorArgs(),
  });

  @override
  Widget build(BuildContext context) {
    final planner = context.read<AppDependencies>().planner;
    final initial = args.goal == null
        ? PlannerGoalEditorStarts.initial(DateTime.now(), args.seed)
        : PlannerGoalEditorStarts.from(args.goal!);
    final loaders = PlannerGoalLinkLoaders(
      tasks: planner.taskOptions,
      notes: planner.noteOptions,
      milestones: planner.milestoneOptions,
    );
    return BlocProvider(
      create: (_) => PlannerGoalEditorBloc(
        createGoal: planner.goals.createGoal,
        updateGoal: planner.goals.updateGoal,
        initial: initial,
      ),
      child: BlocConsumer<PlannerGoalEditorBloc, PlannerGoalEditorState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, s) {
          if (s.status == PlannerGoalEditorStatus.saved)
            Navigator.pop(context, true);
          if (s.status == PlannerGoalEditorStatus.failure) {
            AppSnackBar.showError(context, s.errorMessage ?? 'Try again');
          }
        },
        buildWhen: (a, b) => a.step != b.step,
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(
              title: args.goal == null ? 'New goal' : 'Edit goal',
              showBack: true,
            ),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: Column(
                children: [
                  const PlannerGoalStepHeader(),
                  Expanded(
                    child: IndexedStack(
                      index: s.step,
                      children: [
                        const PlannerGoalChooseStep(),
                        const PlannerGoalDefineStep(),
                        PlannerGoalTrackStep(loaders: loaders),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            floatingActionButton: const PlannerGoalEditorFooter(),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }
}
