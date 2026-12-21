import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/planner_vision/presentation/widgets/vision_step_tile.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_typography.dart';

/// The Vision board segment: ten-year ideas and the guided plan.
class PlannerVisionEntryPanel extends StatelessWidget {
  const PlannerVisionEntryPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    void go(String route) => Navigator.pushNamed(context, route);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          'Plan the next ten years, then pick up to four priorities for the next 12 months. Everything here is private.',
          style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
        ),
        const SizedBox(height: 16),
        VisionStepTile(
          number: 1,
          title: 'Vision board',
          subtitle: 'Ideas by year and four priority slots',
          done: false,
          onTap: () => go(AppRoutes.activityPlannerVisionBoard),
        ),
        VisionStepTile(
          number: 2,
          title: 'Guided plan',
          subtitle: 'About me, timeline and lessons. Optional.',
          done: false,
          onTap: () => go(AppRoutes.activityPlannerVisionGuide),
        ),
      ],
    );
  }
}
