import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// How to add a widget by hand, for an iPhone (which does not let an app do
/// it) and for an Android launcher that refuses.
class WidgetStepsCard extends StatelessWidget {
  const WidgetStepsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final ios = Theme.of(context).platform == TargetPlatform.iOS;
    final steps = ios
        ? const [
            'Press and hold an empty spot on your home screen.',
            'Tap the + at the top.',
            'Search for Peers and pick the widget you want.',
            'Tap Add Widget.',
          ]
        : const [
            'Press and hold an empty spot on your home screen.',
            'Tap Widgets.',
            'Find Peers and pick the widget you want.',
            'Drag it where you want it.',
          ];
    return Container(
      width: double.infinity,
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
            ios ? 'Add it on your iPhone' : 'Add it by hand',
            style: AppTypography.bodyLarge.copyWith(
              color: p.textPrimary,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (ios) ...[
            const SizedBox(height: 4),
            Text(
              'iPhone does not let an app add a widget for you.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ],
          const SizedBox(height: 12),
          for (final (i, s) in steps.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Text(
                      '${i + 1}.',
                      style: AppTypography.bodyLarge.copyWith(color: p.accent),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      s,
                      style: AppTypography.bodyLarge.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
