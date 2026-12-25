import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../../domain/entities/roadmap_entities.dart';
import '../../bloc/roadmap_summary_cubit.dart';

/// Above the goals: go on with the roadmap, or review it when it is time.
/// Once it is finished and no review is due, the goals have the room.
class RoadmapCard extends StatelessWidget {
  const RoadmapCard({super.key, required this.onOpen, required this.onAll});
  final ValueChanged<RoadmapStep?> onOpen;
  final VoidCallback onAll;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<RoadmapSummaryCubit, RoadmapSummaryState>(
        builder: (context, state) {
          final roadmap = state.roadmap;
          if (roadmap == null) return const SizedBox.shrink();
          if (roadmap.isReviewDue) {
            return _frame(
              context,
              'Review your vision',
              'See if your answers still fit.',
              null,
              'Review now',
              onAll,
            );
          }
          if (roadmap.isFinished) return const SizedBox.shrink();
          final total = RoadmapStep.values.length;
          return _frame(
            context,
            'My 10-year roadmap',
            '${roadmap.doneCount} of $total steps done',
            roadmap.doneCount / total,
            roadmap.doneCount == 0 ? 'Start' : 'Continue',
            () => onOpen(null),
          );
        },
      );

  Widget _frame(
    BuildContext context,
    String title,
    String detail,
    double? progress,
    String action,
    VoidCallback onAction,
  ) {
    final p = PlannerPalette.of(context);
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.titleMedium.copyWith(color: p.textPrimary),
          ),
          Text(
            detail,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            RoadmapProgress(progress),
          ],
          const SizedBox(height: 16),
          PlannerPrimaryButton(label: action, onPressed: onAction),
          if (progress != null)
            Center(
              child: TextButton(
                onPressed: onAll,
                child: const Text('See all steps'),
              ),
            ),
        ],
      ),
    );
  }
}

class RoadmapProgress extends StatelessWidget {
  const RoadmapProgress(this.value, {super.key});
  final double value;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return LinearProgressIndicator(
      value: value,
      minHeight: 4,
      borderRadius: BorderRadius.circular(4),
      color: p.accent,
      backgroundColor: p.accent.withValues(alpha: .12),
    );
  }
}
