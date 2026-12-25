import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/router/app_router.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_error_view.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../../../activity_planner/presentation/widgets/planner_side_bar_card.dart';
import '../../../../activity_planner/presentation/widgets/planner_skeleton_list.dart';
import '../../../domain/entities/roadmap_entities.dart';
import '../../bloc/roadmap_summary_cubit.dart';
import 'roadmap_steps.dart';

/// The Roadmap view in the Goals tab.
class RoadmapPanel extends StatelessWidget {
  const RoadmapPanel({super.key, required this.onOpen});
  final ValueChanged<RoadmapStep?> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final cubit = context.read<RoadmapSummaryCubit>();
    return BlocBuilder<RoadmapSummaryCubit, RoadmapSummaryState>(
      builder: (context, state) {
        final roadmap = state.roadmap;
        if (roadmap == null) {
          return state.errorMessage == null
              ? const PlannerSkeletonList()
              : AppErrorView(
                  message: state.errorMessage,
                  screenName: 'Roadmap',
                  onRetry: cubit.load,
                );
        }
        final rules = roadmap.rules;
        return RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              if (rules.isNotEmpty)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: .1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    // Another one each day.
                    rules[DateTime.now().day % rules.length],
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              if (roadmap.isReviewDue) ...[
                const SizedBox(height: 16),
                PlannerPrimaryButton(
                  label: 'I have reviewed it',
                  onPressed: cubit.markReviewed,
                ),
              ],
              RoadmapSteps(roadmap, onOpen: onOpen),
              if (roadmap.priorities.isNotEmpty) ...[
                const SizedBox(height: 16),
                PlannerSideBarCard(
                  accent: p.accent,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.activityPlannerVisionBoard,
                  ),
                  child: Text(
                    'Plan your top goals in detail: SMART check and next action',
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Icon(Icons.lock_outline, size: 20, color: p.textSecondary),
                  const SizedBox(width: 8),
                  Text(
                    'Only you can see this',
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
