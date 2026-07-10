import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class PremiumBadgeWidget extends StatelessWidget {
  const PremiumBadgeWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          "Unlimited Premium",
          style: AppTypography.headingMedium.copyWith(
            color: AppColor.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          "Everything unlocked. Advanced tools,\nsmart features, and full experience without limits.",
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColor.textSecondary,
          ),
        ),
      ],
    );
  }
}
