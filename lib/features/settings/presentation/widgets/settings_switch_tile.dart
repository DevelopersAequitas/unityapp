import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Reusable settings switch tile widget with consistent icon, title, subtitle,
/// whole-tile tap gesture, and a premium custom animated toggle switch.
class SettingsSwitchTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  const SettingsSwitchTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onChanged != null;
    final Color iconBgColor = isEnabled
        ? AppColor.primary.withValues(alpha: 0.08)
        : AppColor.textSecondary.withValues(alpha: 0.05);
    final Color iconColor = isEnabled
        ? AppColor.primary
        : AppColor.textSecondary.withValues(alpha: 0.35);

    return InkWell(
      onTap: isEnabled ? () => onChanged!(!value) : null,
      splashColor: AppColor.primary.withValues(alpha: 0.04),
      highlightColor: AppColor.primary.withValues(alpha: 0.02),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 42.0,
              height: 42.0,
              decoration: BoxDecoration(
                color: iconBgColor,
                borderRadius: BorderRadius.circular(12.0),
              ),
              child: Icon(
                icon,
                size: 21.0,
                color: iconColor,
              ),
            ),
            const SizedBox(width: 14.0),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: AppTypography.bodyMedium.copyWith(
                      color: isEnabled
                          ? AppColor.textPrimary
                          : AppColor.textSecondary.withValues(alpha: 0.45),
                      fontWeight: FontWeight.w600,
                      fontSize: 14.0,
                    ),
                  ),
                  const SizedBox(height: 3.0),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: isEnabled
                          ? AppColor.textSecondary
                          : AppColor.textSecondary.withValues(alpha: 0.35),
                      fontSize: 12.0,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12.0),
            _CustomToggleSwitch(
              value: value,
              isEnabled: isEnabled,
            ),
          ],
        ),
      ),
    );
  }
}

class _CustomToggleSwitch extends StatelessWidget {
  final bool value;
  final bool isEnabled;

  const _CustomToggleSwitch({
    required this.value,
    required this.isEnabled,
  });

  @override
  Widget build(BuildContext context) {
    final Color trackColor = !isEnabled
        ? AppColor.textSecondary.withValues(alpha: 0.15)
        : (value
            ? AppColor.primary
            : AppColor.dividerLight.withValues(alpha: 0.9));

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeInOut,
      width: 48.0,
      height: 28.0,
      padding: const EdgeInsets.all(3.0),
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(16.0),
      ),
      child: AnimatedAlign(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeInOut,
        alignment: value ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          width: 22.0,
          height: 22.0,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isEnabled
                ? Colors.white
                : Colors.white.withValues(alpha: 0.7),
            boxShadow: isEnabled
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 4.0,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
        ),
      ),
    );
  }
}
