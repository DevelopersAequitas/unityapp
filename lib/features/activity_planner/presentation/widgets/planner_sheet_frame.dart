import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// Shared layout of the planner bottom sheets: an icon and title header, the
/// sheet's section cards, then one primary action. It scrolls and keeps clear
/// of the keyboard.
class PlannerSheetFrame extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const PlannerSheetFrame({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
  });

  /// Rounded top corners that match the cards inside the sheet.
  static const shape = RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  );

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(
                  width: 32,
                  height: 32,
                  child: Icon(icon, size: 20, color: p.accent),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleMedium.copyWith(
                    color: p.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}
