import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';

class PlannerFieldLabel extends StatelessWidget {
  final String text;

  const PlannerFieldLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: AppTypography.labelSmall.copyWith(
          color: p.textSecondary,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
