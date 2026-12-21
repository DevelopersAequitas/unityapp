import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

class PlannerEmptyState extends StatelessWidget {
  final IconData icon;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  /// Shown under the action, such as suggestions for this section.
  final Widget? footer;

  const PlannerEmptyState({
    super.key,
    required this.icon,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    // It scrolls when the space is short, so it never overflows.
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 24, color: p.textDisabled),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: AppTypography.bodyLarge.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: onAction,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(44, 44),
                    ),
                    child: Text(
                      actionLabel,
                      style: AppTypography.bodyLarge.copyWith(
                        color: p.accent,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (footer != null) ...[
                    const SizedBox(height: 16),
                    SizedBox(width: double.infinity, child: footer),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
