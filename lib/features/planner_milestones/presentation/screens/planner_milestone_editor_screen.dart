import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/domain/entities/planner_link_option.dart';
import 'package:unity_app/features/activity_planner/presentation/templates/planner_template.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../bloc/planner_milestone_editor_bloc.dart';
import '../bloc/planner_milestone_editor_state.dart';
import '../widgets/editor/planner_milestone_delete_button.dart';
import '../widgets/editor/planner_milestone_editor_footer.dart';
import '../widgets/editor/planner_milestone_inputs.dart';
import '../widgets/editor/planner_milestone_links.dart';
import '../widgets/editor/planner_milestone_reminders.dart';

/// Arguments for the editor: an existing milestone, or a goal to pre-link.
class PlannerMilestoneEditorArgs {
  final PlannerMilestoneEntity? milestone;
  final PlannerLinkOption? goal;
  final PlannerTemplate? template;

  const PlannerMilestoneEditorArgs({this.milestone, this.goal, this.template});
}

/// Pops with `true` when a milestone was saved or deleted.
class PlannerMilestoneEditorScreen extends StatelessWidget {
  final PlannerMilestoneEditorArgs args;

  const PlannerMilestoneEditorScreen({
    super.key,
    this.args = const PlannerMilestoneEditorArgs(),
  });

  @override
  Widget build(BuildContext context) {
    final planner = context.read<AppDependencies>().planner;
    final deps = planner.milestones;
    return BlocProvider(
      create: (_) => PlannerMilestoneEditorBloc(
        createMilestone: deps.createMilestone,
        updateMilestone: deps.updateMilestone,
        deleteMilestone: deps.deleteMilestone,
        initial: PlannerMilestoneEditorState.from(
          args.milestone,
          goal: args.goal,
          template: args.template,
        ),
      ),
      child:
          BlocListener<PlannerMilestoneEditorBloc, PlannerMilestoneEditorState>(
            listenWhen: (a, b) => a.status != b.status,
            listener: (context, s) {
              if (s.status == PlannerMilestoneEditorStatus.saved ||
                  s.status == PlannerMilestoneEditorStatus.deleted) {
                Navigator.pop(context, true);
              } else if (s.status == PlannerMilestoneEditorStatus.failure) {
                AppSnackBar.showError(context, s.errorMessage ?? 'Try again');
              }
            },
            child: PlannerBackdrop(
              child: Scaffold(
                backgroundColor: AppColor.transparent,
                appBar: AppCommonBar(
                  title: args.milestone == null
                      ? 'New milestone'
                      : 'Edit milestone',
                  showBack: true,
                ),
                body: ResponsiveContainer(
                  maxWidth: 640,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
                    children: [
                      const PlannerMilestoneInputs(),
                      PlannerMilestoneLinks(goalLoader: planner.goalOptions),
                      const PlannerMilestoneReminders(),
                      const PlannerMilestoneDeleteButton(),
                    ],
                  ),
                ),
                floatingActionButton: const PlannerMilestoneEditorFooter(),
                floatingActionButtonLocation:
                    FloatingActionButtonLocation.centerFloat,
              ),
            ),
          ),
    );
  }
}
