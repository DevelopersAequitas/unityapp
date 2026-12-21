import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

/// Progress bar with a marker for where steady effort would put the member.
class PlannerGoalProgressBar extends StatelessWidget {
  final double progress;
  final double? expected;

  const PlannerGoalProgressBar({
    super.key,
    required this.progress,
    this.expected,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Semantics(
      label: 'Progress ${(progress * 100).round()} percent',
      child: SizedBox(
        height: 12,
        child: LayoutBuilder(
          builder: (context, c) {
            final marker = expected == null ? null : c.maxWidth * expected!;
            return Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Container(
                  height: 8,
                  width: c.maxWidth * progress,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                if (marker != null)
                  Positioned(
                    left: (marker - 1).clamp(0.0, c.maxWidth - 2),
                    child: Container(
                      width: 2,
                      height: 12,
                      color: p.textPrimary,
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
