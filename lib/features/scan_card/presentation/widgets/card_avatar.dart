import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';

/// Initials on a tinted circle, the picture of a card.
class CardAvatar extends StatelessWidget {
  final String initials;
  final double size;

  const CardAvatar({super.key, required this.initials, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.accent.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: SizedBox(
        width: size,
        height: size,
        child: Center(
          child: Text(
            initials.isEmpty ? '?' : initials,
            style: AppTypography.titleMedium.copyWith(color: p.accent),
          ),
        ),
      ),
    );
  }
}
