import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// A small option under the text box. It shows what is set, in the accent
/// colour, and either opens a menu of choices or switches on and off. The
/// touch area is 44 pixels tall.
class PlannerOptionChip<T> extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;

  /// Choices for a menu. Leave null for a chip that only toggles.
  final List<PopupMenuEntry<T>> Function(BuildContext)? menu;
  final ValueChanged<T>? onSelected;
  final VoidCallback? onTap;

  const PlannerOptionChip({
    super.key,
    required this.icon,
    required this.label,
    this.isActive = false,
    this.menu,
    this.onSelected,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final color = isActive ? p.accent : p.textSecondary;
    final body = Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: ShapeDecoration(
        color: isActive
            ? p.accent.withValues(alpha: 0.1)
            : AppColor.transparent,
        shape: StadiumBorder(
          side: BorderSide(color: isActive ? p.accent : p.border),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(
            label,
            maxLines: 1,
            style: AppTypography.bodySmall.copyWith(color: color),
          ),
        ],
      ),
    );
    final entries = menu;
    if (entries == null) {
      return Semantics(
        button: true,
        selected: isActive,
        label: label,
        child: GestureDetector(onTap: onTap, child: body),
      );
    }
    return PopupMenuButton<T>(
      tooltip: label,
      padding: EdgeInsets.zero,
      onSelected: onSelected,
      itemBuilder: entries,
      child: body,
    );
  }
}
