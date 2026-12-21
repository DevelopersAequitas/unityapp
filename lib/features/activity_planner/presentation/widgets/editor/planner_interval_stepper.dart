import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';

/// "Every 2": a number between 1 and 30 with minus and plus buttons.
class PlannerIntervalStepper extends StatelessWidget {
  final int interval;
  final ValueChanged<int> onChanged;

  const PlannerIntervalStepper({
    super.key,
    required this.interval,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Row(
      children: [
        IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: 'Fewer',
          onPressed: interval > 1 ? () => onChanged(interval - 1) : null,
          icon: const Icon(Icons.remove, size: 20),
        ),
        Text(
          'Every $interval',
          style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
        ),
        IconButton(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          tooltip: 'More',
          onPressed: interval < 30 ? () => onChanged(interval + 1) : null,
          icon: const Icon(Icons.add, size: 20),
        ),
      ],
    );
  }
}
