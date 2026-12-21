import 'package:flutter/material.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../utils/planner_palette.dart';

/// Single or multi select chip row. Selection state lives in the bloc.
class PlannerChoiceChips<T> extends StatelessWidget {
  final List<T> options;
  final bool Function(T) isSelected;
  final String Function(T) label;
  final ValueChanged<T> onTap;

  const PlannerChoiceChips({
    super.key,
    required this.options,
    required this.isSelected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(
              label(option),
              style: AppTypography.bodySmall.copyWith(
                fontWeight: FontWeight.w500,
                color: isSelected(option) ? p.accent : p.textSecondary,
              ),
            ),
            selected: isSelected(option),
            showCheckmark: false,
            backgroundColor: p.surface,
            selectedColor: p.accent.withValues(alpha: 0.1),
            side: BorderSide(color: isSelected(option) ? p.accent : p.border),
            shape: const StadiumBorder(),
            onSelected: (_) => onTap(option),
          ),
      ],
    );
  }
}
