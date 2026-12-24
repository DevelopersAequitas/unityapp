import 'package:flutter/material.dart';

import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';

/// The countdown over the start time or, when live, over the time left.
class HomeSpeedNetworkingTimes extends StatelessWidget {
  const HomeSpeedNetworkingTimes({
    super.key,
    required this.statusText,
    required this.detailText,
    required this.isLive,
  });

  final String statusText;
  final String detailText;
  final bool isLive;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (statusColor, detailColor) = isLive
        ? (AppColor.white, AppColor.white)
        : isDark
        ? (AppColor.darkTextPrimary, AppColor.darkTextSecondary)
        : (AppColor.primaryBlue, AppColor.lightTextSecondary);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          statusText,
          style: AppTypography.bodyMedium.copyWith(
            color: statusColor,
            fontWeight: FontWeight.w500,
            // Digits keep one width, so the ticking countdown does not shake.
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        Text(
          detailText,
          style: AppTypography.bodySmall.copyWith(
            color: detailColor,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
