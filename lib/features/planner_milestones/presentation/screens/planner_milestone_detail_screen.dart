import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../bloc/planner_milestone_detail_bloc.dart';
import '../bloc/planner_milestone_detail_state.dart';
import '../widgets/detail/planner_milestone_actions.dart';
import '../widgets/detail/planner_milestone_summary.dart';
import '../widgets/detail/planner_milestone_tasks.dart';
import 'planner_milestone_editor_screen.dart';

/// Pops with `true` when anything changed so the list can refresh.
class PlannerMilestoneDetailScreen extends StatelessWidget {
  final PlannerMilestoneEntity milestone;

  const PlannerMilestoneDetailScreen({super.key, required this.milestone});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => PlannerMilestoneDetailBloc(
        milestone: milestone,
        addTask: deps.milestones.addTask,
        updateTaskStatus: deps.updateTaskStatus,
        achieve: deps.milestones.achieve,
        reschedule: deps.milestones.reschedule,
        uploadEvidence: deps.milestones.uploadEvidence,
      ),
      child:
          BlocConsumer<PlannerMilestoneDetailBloc, PlannerMilestoneDetailState>(
            listenWhen: (a, b) =>
                b.errorMessage != null || b.infoMessage != null,
            listener: (context, s) {
              if (s.errorMessage != null)
                AppSnackBar.showError(context, s.errorMessage!);
              if (s.infoMessage != null)
                AppSnackBar.showSuccess(context, s.infoMessage!);
            },
            builder: (context, s) => PopScope<bool>(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) Navigator.pop(context, s.didChange);
              },
              child: PlannerBackdrop(
                child: Scaffold(
                  backgroundColor: AppColor.transparent,
                  appBar: AppCommonBar(title: 'Milestone', showBack: true),
                  body: ResponsiveContainer(
                    maxWidth: 640,
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        PlannerSectionCard(
                          title: 'Milestone',
                          icon: Icons.flag_outlined,
                          child: PlannerMilestoneSummary(
                            milestone: s.milestone,
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerLeft,
                          child: TextButton(
                            onPressed: () => _edit(context, s),
                            style: TextButton.styleFrom(
                              minimumSize: const Size(44, 44),
                            ),
                            child: Text(
                              'Edit details',
                              style: TextStyle(color: p.accent),
                            ),
                          ),
                        ),
                        PlannerMilestoneTasks(
                          milestone: s.milestone,
                          enabled: !s.isBusy,
                        ),
                      ],
                    ),
                  ),
                  bottomNavigationBar: PlannerMilestoneActions(
                    milestone: s.milestone,
                    isBusy: s.isBusy,
                  ),
                ),
              ),
            ),
          ),
    );
  }

  Future<void> _edit(
    BuildContext context,
    PlannerMilestoneDetailState s,
  ) async {
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerMilestoneEditor,
      arguments: PlannerMilestoneEditorArgs(milestone: s.milestone),
    );
    if (changed == true && context.mounted) Navigator.pop(context, true);
  }
}
