import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

/// A large button for the scanner: an icon above a word, so it stays narrow
/// and readable at any text size. Fills the space it is given. [color] is
/// white on the camera and a dark colour on a light screen.
class CardScanButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color color;

  const CardScanButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color = AppColor.white,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final shown = color.withValues(alpha: enabled ? 1 : 0.4);
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64, minWidth: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 24, color: shown),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyLarge.copyWith(color: shown),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
