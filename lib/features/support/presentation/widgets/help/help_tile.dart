import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/feature_svg_icon.dart';

/// A row like the ones in the Menu: its icon, a title and a small line.
class HelpTile extends StatelessWidget {
  const HelpTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
    this.caption = '',
    this.onLongPress,
  });

  /// The name of a drawing in assets/icons-svg.
  final String icon;
  final String title, caption;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    return InkWell(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            HelpIcon(icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyLarge.copyWith(
                      color: isDark
                          ? AppColor.darkTextPrimary
                          : AppColor.lightTextPrimary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  if (caption.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      caption,
                      style: AppTypography.bodySmall.copyWith(color: muted),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right_rounded, size: 20, color: muted),
          ],
        ),
      ),
    );
  }
}

/// The app's two-colour drawings on their pale square.
class HelpIcon extends StatelessWidget {
  const HelpIcon(this.name, {super.key, this.size = 36});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      // The drawings are dark blue, so their square stays light in dark mode.
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColor.badgeBlueBg
          : AppColor.primaryBlue.withValues(alpha: .1),
      borderRadius: BorderRadius.circular(12),
    ),
    child: FeatureSvgIcon(assetName: name, size: size * .75),
  );
}
