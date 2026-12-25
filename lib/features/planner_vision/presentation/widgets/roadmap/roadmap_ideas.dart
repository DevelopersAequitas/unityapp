import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';

/// Examples to tap, for when nothing comes to mind.
class RoadmapIdeas extends StatelessWidget {
  const RoadmapIdeas(
    this.ideas, {
    super.key,
    required this.onTap,
    this.isPicked,
  });
  final List<String> ideas;
  final ValueChanged<String>? onTap;
  final bool Function(String idea)? isPicked;

  @override
  Widget build(BuildContext context) {
    if (ideas.isEmpty) return const SizedBox.shrink();
    final p = PlannerPalette.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          'Ideas to tap',
          style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          children: [
            for (final idea in ideas)
              ChoiceChip(
                label: Text(idea),
                selected: isPicked?.call(idea) ?? false,
                showCheckmark: false,
                onSelected: onTap == null ? null : (_) => onTap!(idea),
                selectedColor: p.accent.withValues(alpha: .16),
                backgroundColor: p.surface,
                side: BorderSide(
                  color: (isPicked?.call(idea) ?? false) ? p.accent : p.border,
                ),
                shape: const StadiumBorder(),
                labelStyle: AppTypography.bodyMedium.copyWith(
                  color: p.textPrimary,
                ),
              ),
          ],
        ),
      ],
    );
  }
}
