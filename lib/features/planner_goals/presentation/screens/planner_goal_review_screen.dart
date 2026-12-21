import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';

import '../../../../core/di/app_dependencies.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../bloc/planner_goal_review_bloc.dart';
import '../widgets/detail/planner_goal_review_form.dart';

/// Pops with the updated goal after a review, or null when left unchanged.
class PlannerGoalReviewScreen extends StatelessWidget {
  final PlannerGoalEntity goal;

  const PlannerGoalReviewScreen({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner.goals;
    return BlocProvider(
      create: (_) => PlannerGoalReviewBloc(
        goalId: goal.id,
        submitReview: deps.submitReview,
        saveAchievement: deps.saveAchievement,
      ),
      child: BlocConsumer<PlannerGoalReviewBloc, PlannerGoalReviewState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, s) {
          if (s.status == PlannerReviewStatus.saved)
            Navigator.pop(context, s.result);
          if (s.status == PlannerReviewStatus.failure) {
            AppSnackBar.showError(context, s.errorMessage ?? 'Try again');
          }
        },
        buildWhen: (a, b) => a.status != b.status,
        builder: (context, s) => PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(title: 'Review goal', showBack: true),
            body: ResponsiveContainer(
              maxWidth: 640,
              child: PlannerGoalReviewForm(goal: goal),
            ),
            floatingActionButton: PlannerFloatingSave(
              label: 'Save review',
              isLoading: s.status == PlannerReviewStatus.saving,
              onPressed: () => context.read<PlannerGoalReviewBloc>().add(
                const PlannerGoalReviewSubmitted(),
              ),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }
}
