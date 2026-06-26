import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

class ProfileCompletionBanner extends StatelessWidget {
  final int completionPercentage;
  final double Function(double) scaleFor;
  final VoidCallback onCompletePressed;

  const ProfileCompletionBanner({
    super.key,
    required this.completionPercentage,
    required this.scaleFor,
    required this.onCompletePressed,
  });

  @override
  Widget build(BuildContext context) {
    final int pct = completionPercentage.clamp(0, 100);
    final radius = scaleFor(14);

    return Container(
      padding: EdgeInsets.all(scaleFor(14)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Circular progress ring
          SizedBox(
            width: scaleFor(52),
            height: scaleFor(52),
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: scaleFor(52),
                  height: scaleFor(52),
                  child: CircularProgressIndicator(
                    value: pct / 100,
                    strokeWidth: scaleFor(5),
                    backgroundColor: AppColor.backgroundDark,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColor.primary,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                ),
                Text(
                  '$pct%',
                  style: TextStyle(
                    color: AppColor.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: scaleFor(12),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: scaleFor(14)),
          // Text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Complete your profile',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w600,
                    fontSize: scaleFor(13),
                  ),
                ),
                SizedBox(height: scaleFor(2)),
                Text(
                  'Unlock full network potential',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColor.textSecondary,
                    fontSize: scaleFor(11),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: scaleFor(10)),
          // Finish button
          PrimaryPillButton(
            label: 'Finish',
            isAnimated: false,
            minWidth: scaleFor(72),
            height: scaleFor(34),
            borderRadius: scaleFor(10),
            padding: EdgeInsets.symmetric(
              horizontal: scaleFor(14),
              vertical: scaleFor(7),
            ),
            textStyle: TextStyle(
              fontSize: scaleFor(12),
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            onPressed: onCompletePressed,
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.15, end: 0);
  }
}
