import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_side_bar_card.dart';

import '../../../../core/theme/app_typography.dart';

/// A row for one planning step with a done mark.
class VisionStepTile extends StatelessWidget {
  final int number;
  final String title;
  final String subtitle;
  final bool done;
  final VoidCallback onTap;

  const VisionStepTile({
    super.key,
    required this.number,
    required this.title,
    required this.subtitle,
    required this.done,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: PlannerSideBarCard(
        accent: done ? p.accent : p.textDisabled,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Text(
                '0$number',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.bodyLarge.copyWith(
                        fontWeight: FontWeight.w500,
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: AppTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                done ? Icons.check_circle_outline : Icons.chevron_right,
                size: 20,
                color: done ? p.accent : p.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
