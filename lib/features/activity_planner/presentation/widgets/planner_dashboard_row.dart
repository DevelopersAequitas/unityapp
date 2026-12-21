import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// Rows of one dashboard section on a single surface, divided by hairlines.
/// Compact lists read faster than a separate card for every line.
class PlannerDashboardGroup extends StatelessWidget {
  final List<Widget> children;

  const PlannerDashboardGroup({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) Divider(height: 1, color: p.border),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

/// One line of a dashboard section: an icon, a title, a detail line and an
/// optional progress bar underneath.
class PlannerDashboardRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final bool isAlert;
  final Widget? below;
  final VoidCallback onTap;

  const PlannerDashboardRow({
    super.key,
    required this.icon,
    required this.title,
    required this.detail,
    required this.onTap,
    this.isAlert = false,
    this.below,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final color = isAlert ? p.danger : p.accent;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: SizedBox(
                width: 32,
                height: 32,
                child: Icon(icon, size: 20, color: color),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                  Text(
                    detail,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: isAlert ? p.danger : p.textSecondary,
                    ),
                  ),
                  if (below != null) ...[const SizedBox(height: 8), below!],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
