import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ProfileSettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool showImportantBadge;
  final int? completionPercentage;

  const ProfileSettingsTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.showImportantBadge = false,
    this.completionPercentage,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 13.0, vertical: 13.0),
          child: Row(
            children: [
              SizedBox(
                width: 44,
                height: 44,
                child: Container(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColor.primaryUltraLight,
                  ),
                  alignment: Alignment.center,
                  child: Icon(icon, color: AppColor.primary, size: 22),
                ),
              ),
              const SizedBox(width: 13.0),
              Expanded(
                child: Text(
                  label,
                  style: AppTypography.bodyLarge.copyWith(
                    color: AppColor.black,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (showImportantBadge) ...[
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE53935),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'Important',
                    style: AppTypography.caption.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),
              ],
              if (completionPercentage != null) ...[
                Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 30,
                      height: 30,
                      child: CircularProgressIndicator(
                        value: completionPercentage! / 100.0,
                        backgroundColor: AppColor.divider.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColor.primary),
                        strokeWidth: 3.0,
                      ),
                    ),
                    Text(
                      '${completionPercentage!}%',
                      style: AppTypography.caption.copyWith(
                        fontWeight: FontWeight.w800,
                        fontSize: 8,
                        color: AppColor.textHeading,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 10.0),
              ],
              const Icon(
                Iconsax.arrow_right_3,
                size: 18,
                color: AppColor.iconSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
