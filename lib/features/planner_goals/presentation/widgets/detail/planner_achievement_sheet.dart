import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_primary_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_sheet_frame.dart';
import '../../../../../core/di/app_dependencies.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_goal_review_bloc.dart';
import '../../utils/planner_goal_formatters.dart';
import 'planner_audience_card.dart';

/// Confirm the result, save the achievement privately, and optionally share
/// it. Sharing always shows a preview and needs a second confirmation.
class PlannerAchievementSheet extends StatelessWidget {
  final PlannerGoalEntity goal;

  const PlannerAchievementSheet({super.key, required this.goal});

  /// Returns the updated goal once the achievement is saved.
  static Future<PlannerGoalEntity?> show(
    BuildContext context,
    PlannerGoalEntity goal,
  ) {
    final deps = context.read<AppDependencies>().planner.goals;
    return showModalBottomSheet<PlannerGoalEntity>(
      context: context,
      showDragHandle: true,
      shape: PlannerSheetFrame.shape,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => PlannerGoalReviewBloc(
          goalId: goal.id,
          submitReview: deps.submitReview,
          saveAchievement: deps.saveAchievement,
        ),
        child: PlannerAchievementSheet(goal: goal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerGoalReviewBloc>();
    return BlocConsumer<PlannerGoalReviewBloc, PlannerGoalReviewState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, s) {
        if (s.status == PlannerReviewStatus.saved)
          Navigator.pop(context, s.result);
      },
      builder: (context, s) {
        final sharing = s.share && s.audience != PlannerAudience.self;
        return PlannerSheetFrame(
          title: 'Confirm your result',
          icon: Icons.emoji_events_outlined,
          children: [
            PlannerSectionCard(
              title: goal.name,
              icon: Icons.flag_outlined,
              child: Text(
                '${PlannerGoalFormatters.value(goal, goal.current)} of ${PlannerGoalFormatters.value(goal, goal.target)}. It is saved to your personal timeline and stays private unless you share it.',
                style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
              ),
            ),
            PlannerAudienceCard(goal: goal, state: s, bloc: bloc),
            PlannerPrimaryButton(
              label: sharing ? 'Confirm and share' : 'Save achievement',
              isLoading: s.status == PlannerReviewStatus.saving,
              onPressed: () =>
                  bloc.add(const PlannerGoalAchievementConfirmed()),
            ),
          ],
        );
      },
    );
  }
}
