import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';

/// Rows that belong together, in one card under a small label.
class HelpGroup extends StatelessWidget {
  const HelpGroup({super.key, this.label = '', required this.children});
  final String label;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final border = isDark ? AppColor.darkBorder : AppColor.lightBorder;
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 8),
              child: Semantics(
                header: true,
                child: Text(
                  label.toUpperCase(),
                  style: AppTypography.labelSmall.copyWith(
                    color: isDark
                        ? AppColor.darkTextSecondary
                        : AppColor.lightTextSecondary,
                    letterSpacing: .5,
                  ),
                ),
              ),
            ),
          Material(
            color: isDark ? AppColor.darkSurface : AppColor.lightSurface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(color: border),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (index, child) in children.indexed) ...[
                  // Starts under the text, like the Menu.
                  if (index > 0) Divider(height: 1, indent: 60, color: border),
                  child,
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
