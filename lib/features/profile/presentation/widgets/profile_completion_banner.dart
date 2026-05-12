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
    final radius = scaleFor(12);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.15),
            blurRadius: 20,
            offset: const Offset(0, 10),
            spreadRadius: 2,
          ),
        ],
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.1),
          width: 1.5,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: scaleFor(12),
          vertical: scaleFor(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.only(
                left: 12,
                right: 10,
                bottom: 10,
                top: 10,
              ),
              decoration: BoxDecoration(
                color: AppColor.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Text(
                '$pct%',
                style: AppTypography.caption.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: scaleFor(12),
                ),
              ),
            ),
            SizedBox(width: scaleFor(12)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Complete Your Profile',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textHeading,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Unlock full network potential',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: scaleFor(10)),
            PrimaryPillButton(
              label: 'Finish',
              isAnimated: true,
              minWidth: scaleFor(80),
              height: scaleFor(36),
              borderRadius: scaleFor(12),
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(12),
                vertical: scaleFor(8),
              ),
              onPressed: onCompletePressed,
            ),
          ],
        ),
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.2, end: 0);
  }
}
