import 'package:flutter/foundation.dart';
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
import '../../domain/entities/planner_goal_entity.dart';
import '../bloc/planner_goal_detail_bloc.dart';
import '../bloc/planner_goal_detail_event.dart';
import '../bloc/planner_goal_detail_state.dart';
import '../widgets/detail/planner_achievement_sheet.dart';
import '../widgets/detail/planner_goal_actions.dart';
import '../widgets/detail/planner_goal_history_sections.dart';
import '../widgets/detail/planner_goal_summary.dart';
import '../widgets/detail/planner_match_dialog.dart';
import 'planner_goal_editor_screen.dart';

/// Pops with `true` when anything changed so the dashboard can refresh.
class PlannerGoalDetailScreen extends StatelessWidget {
  final PlannerGoalEntity goal;

  const PlannerGoalDetailScreen({super.key, required this.goal});

  /// Which state changes the screen answers with a message, a dialog or by
  /// closing. The deleted flag stays set on every later state, so it counts
  /// only when it turns on. Closing twice would also close Home.
  @visibleForTesting
  static bool reactsTo(PlannerGoalDetailState a, PlannerGoalDetailState b) =>
      b.errorMessage != null ||
      (b.possibleMatch != null && a.possibleMatch != b.possibleMatch) ||
      (b.isDeleted && !a.isDeleted);

  @override
  Widget build(BuildContext context) {
    final d = context.read<AppDependencies>().planner.goals;
    final p = PlannerPalette.of(context);
    return BlocProvider(
      create: (_) => PlannerGoalDetailBloc(
        goal: goal,
        getGoal: d.getGoal,
        getCheckIns: d.getCheckIns,
        addCheckIn: d.addCheckIn,
        resolveMatch: d.resolveMatch,
        deleteGoal: d.deleteGoal,
      )..add(const GoalDetailRequested()),
      child: BlocConsumer<PlannerGoalDetailBloc, PlannerGoalDetailState>(
        listenWhen: reactsTo,
        listener: (context, s) {
          if (s.errorMessage != null)
            AppSnackBar.showError(context, s.errorMessage!);
          if (s.possibleMatch != null)
            PlannerMatchDialog.show(context, s.possibleMatch!);
          if (s.isDeleted) Navigator.pop(context, true);
        },
        builder: (context, s) => PopScope<bool>(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) Navigator.pop(context, s.didChange);
          },
          child: PlannerBackdrop(
            child: Scaffold(
              backgroundColor: AppColor.transparent,
              appBar: AppCommonBar(title: 'Goal', showBack: true),
              body: ResponsiveContainer(
                maxWidth: 640,
                child: ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    PlannerSectionCard(
                      title: 'Goal',
                      icon: Icons.track_changes_outlined,
                      child: PlannerGoalSummary(goal: s.goal),
                    ),
                    PlannerSectionCard(
                      title: 'History',
                      icon: Icons.history,
                      child: PlannerGoalHistorySections(
                        goal: s.goal,
                        checkIns: s.checkIns,
                      ),
                    ),
                    TextButton(
                      onPressed: () => _edit(context, s.goal),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        'Edit goal',
                        style: TextStyle(color: p.accent),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _delete(context),
                      style: TextButton.styleFrom(
                        minimumSize: const Size.fromHeight(44),
                      ),
                      child: Text(
                        'Delete goal',
                        style: TextStyle(color: p.danger),
                      ),
                    ),
                  ],
                ),
              ),
              bottomNavigationBar: PlannerGoalActions(
                goal: s.goal,
                isBusy: s.isBusy,
                onReview: () => _review(context, s.goal),
                onAchieve: () => _achieve(context, s.goal),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _review(BuildContext context, PlannerGoalEntity g) async {
    final bloc = context.read<PlannerGoalDetailBloc>();
    final updated = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerGoalReview,
      arguments: g,
    );
    if (updated is PlannerGoalEntity) bloc.add(GoalDetailReplaced(updated));
  }

  Future<void> _achieve(BuildContext context, PlannerGoalEntity g) async {
    final bloc = context.read<PlannerGoalDetailBloc>();
    final updated = await PlannerAchievementSheet.show(context, g);
    if (updated != null) bloc.add(GoalDetailReplaced(updated));
  }

  Future<void> _edit(BuildContext context, PlannerGoalEntity g) async {
    final bloc = context.read<PlannerGoalDetailBloc>();
    final changed = await Navigator.pushNamed(
      context,
      AppRoutes.activityPlannerGoalEditor,
      arguments: PlannerGoalEditorArgs(goal: g),
    );
    if (changed == true) bloc.add(const GoalDetailRequested());
  }

  Future<void> _delete(BuildContext context) async {
    final bloc = context.read<PlannerGoalDetailBloc>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this goal?'),
        content: const Text(
          'Its check-in history is deleted. Linked tasks and notes are kept.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) bloc.add(const GoalDeleted());
  }
}
