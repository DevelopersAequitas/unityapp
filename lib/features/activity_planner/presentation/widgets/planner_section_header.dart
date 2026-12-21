import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// Group title of a list: a coloured marker, the name, an optional count and
/// an optional "See all" link.
class PlannerSectionHeader extends StatelessWidget {
  final String title;
  final int? count;
  final bool isAlert;
  final VoidCallback? onSeeAll;

  const PlannerSectionHeader({
    super.key,
    required this.title,
    this.count,
    this.isAlert = false,
    this.onSeeAll,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final color = isAlert ? p.danger : p.accent;
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 12),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: AppTypography.labelSmall.copyWith(
              color: isAlert ? p.danger : p.textSecondary,
              letterSpacing: 0.4,
            ),
          ),
          if (count != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '$count',
                style: AppTypography.labelSmall.copyWith(color: color),
              ),
            ),
          ],
          if (onSeeAll != null) ...[
            const Spacer(),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onSeeAll,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text(
                  'See all',
                  style: AppTypography.labelSmall.copyWith(color: p.accent),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
