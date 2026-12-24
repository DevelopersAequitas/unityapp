import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';

/// Shown wherever a change makes the guests reply again.
class AskAgainHint extends StatelessWidget {
  const AskAgainHint({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Guests who accepted will be asked to accept again.',
    style: AppTypography.bodySmall.copyWith(
      color: PlannerPalette.of(context).textSecondary,
    ),
  );
}
