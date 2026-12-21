import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// Small filter pills in one line. They scroll sideways instead of wrapping
/// to a second line on narrow phones.
class PlannerCompactChips<T> extends StatelessWidget {
  final List<T> options;
  final bool Function(T) isSelected;
  final String Function(T) label;
  final ValueChanged<T> onTap;

  const PlannerCompactChips({
    super.key,
    required this.options,
    required this.isSelected,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: options.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final o = options[i];
          final on = isSelected(o);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => onTap(o),
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: on ? p.accent.withValues(alpha: 0.1) : p.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: on ? p.accent : p.border),
                ),
                child: Text(
                  label(o),
                  style: AppTypography.bodySmall.copyWith(
                    fontWeight: FontWeight.w500,
                    color: on ? p.accent : p.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
