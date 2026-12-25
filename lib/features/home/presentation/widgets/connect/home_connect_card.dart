import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import 'home_connect_button.dart';

/// The shared layout of the Group Discussion and Group Meeting cards.
class HomeConnectCard extends StatelessWidget {
  /// Navy with white text, instead of a blue border.
  final bool isFilled;
  final Widget icon;
  final Widget? tag;
  final String feature;
  final String title;
  final String detail;
  final String action;
  final bool isBusy;
  final VoidCallback onAction;

  /// A tap anywhere else on the card.
  final VoidCallback onOpen;

  const HomeConnectCard({
    super.key,
    this.isFilled = false,
    required this.icon,
    this.tag,
    required this.feature,
    required this.title,
    required this.detail,
    required this.action,
    required this.isBusy,
    required this.onAction,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isLight = isFilled || isDark;
    final primary = isLight ? AppColor.white : AppColor.lightTextPrimary;
    final secondary = isFilled
        ? AppColor.white.withValues(alpha: 0.8)
        : isDark
        ? AppColor.darkTextSecondary
        : AppColor.lightTextSecondary;
    final surface = isDark ? AppColor.darkSurface : AppColor.white;
    final small = AppTypography.bodySmall.copyWith(color: secondary);
    return Material(
      color: isFilled ? AppColor.creativeNavy : surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isFilled ? AppColor.creativeNavy : AppColor.primaryBlue,
          width: 1.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  icon,
                  const SizedBox(width: 8),
                  // Always one line, so both cards line up.
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(feature, style: small),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: AppTypography.titleSmall.copyWith(color: primary),
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  ?tag,
                  Text(detail, style: small),
                ],
              ),
              const SizedBox(height: 8),
              // Keeps both buttons on one line when one title is longer.
              const Spacer(),
              HomeConnectButton(
                label: action,
                isInverted: isFilled,
                isBusy: isBusy,
                onTap: onAction,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
