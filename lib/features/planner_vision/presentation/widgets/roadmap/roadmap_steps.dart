import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/roadmap_entities.dart';

/// All ten steps in their three groups. Any of them can be opened.
class RoadmapSteps extends StatelessWidget {
  const RoadmapSteps(this.roadmap, {super.key, required this.onOpen});
  final RoadmapEntity roadmap;
  final ValueChanged<RoadmapStep> onOpen;

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final group in RoadmapGroup.values) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: Semantics(
              header: true,
              child: Text(
                group.title,
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
            ),
          ),
          for (final step in RoadmapStep.values)
            if (step.group == group) _row(p, step),
        ],
      ],
    );
  }

  Widget _row(PlannerPalette p, RoadmapStep step) {
    final isDone = roadmap.isDone(step);
    final isNext = roadmap.nextStep == step;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => onOpen(step),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(
          children: [
            CircleAvatar(
              radius: 12,
              backgroundColor: isDone
                  ? p.accent
                  : p.accent.withValues(alpha: isNext ? .16 : .08),
              child: isDone
                  ? const Icon(
                      Icons.check_rounded,
                      size: 20,
                      color: AppColor.white,
                      semanticLabel: 'Done',
                    )
                  : Text(
                      '${step.index + 1}',
                      style: AppTypography.labelSmall.copyWith(color: p.accent),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                step.title,
                style: AppTypography.bodyLarge.copyWith(
                  color: isNext ? p.accent : p.textPrimary,
                  fontWeight: isNext ? FontWeight.w500 : FontWeight.w400,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 20, color: p.textSecondary),
          ],
        ),
      ),
    );
  }
}
