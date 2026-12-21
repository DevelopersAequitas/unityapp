import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';

/// "Quick goal" or "Guided plan". Both end in the same goal editor.
class PlannerGoalChooser {
  const PlannerGoalChooser._();

  /// Returns true when something may have changed and lists should refresh.
  static Future<bool> open(BuildContext context) async {
    final guided = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.bolt_outlined, size: 24),
              title: const Text('Quick goal'),
              subtitle: const Text('Set a target in a few taps'),
              onTap: () => Navigator.pop(ctx, false),
            ),
            ListTile(
              minTileHeight: 56,
              leading: const Icon(Icons.explore_outlined, size: 24),
              title: const Text('Guided plan'),
              subtitle: const Text('Reflect first. Optional and private.'),
              onTap: () => Navigator.pop(ctx, true),
            ),
          ],
        ),
      ),
    );
    if (guided == null || !context.mounted) return false;
    final result = await Navigator.pushNamed(
      context,
      guided
          ? AppRoutes.activityPlannerVisionGuide
          : AppRoutes.activityPlannerGoalEditor,
    );
    // The guided plan can create goals through its own screens.
    return guided || result == true;
  }
}
