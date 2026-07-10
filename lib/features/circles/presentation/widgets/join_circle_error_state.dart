import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

class JoinCircleErrorState extends StatelessWidget {
  final String errorMessage;
  final VoidCallback onRetry;
  final double Function(double) scaleFor;
  final double horizontalPadding;

  const JoinCircleErrorState({
    super.key,
    required this.errorMessage,
    required this.onRetry,
    required this.scaleFor,
    required this.horizontalPadding,
  });

  @override
  Widget build(BuildContext context) {
    final s = scaleFor;
    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding * 1.5),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Glowing error circular icon container
            Container(
              height: s(80),
              width: s(80),
              decoration: BoxDecoration(
                color: AppColor.warning.withValues(alpha: 0.08),
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColor.warning.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Center(
                child: Icon(
                  Icons.cloud_off_rounded,
                  size: s(36),
                  color: AppColor.warning,
                ),
              ),
            ),
            SizedBox(height: s(24)),
            // Title & description
            Text(
              'Unable to Load Circles',
              style: AppTypography.title.bold.copyWith(
                color: AppColor.textHeading,
                fontSize: s(18),
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: s(8)),
            Text(
              'We had trouble retrieving the circle directory. Please check your internet connection or try again.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.textSecondary,
                fontSize: s(13),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (errorMessage.isNotEmpty && !errorMessage.contains('Failed to load join requests')) ...[
              SizedBox(height: s(12)),
              Text(
                errorMessage,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColor.textSecondary.withValues(alpha: 0.6),
                  fontSize: s(11),
                  fontStyle: FontStyle.italic,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            SizedBox(height: s(28)),
            // Retry button
            SizedBox(
              width: s(140),
              child: PrimaryPillButton(
                label: 'Try Again',
                onPressed: onRetry,
                isAnimated: true,
                hasElevation: true,
                borderRadius: 12,
                padding: EdgeInsets.symmetric(
                  vertical: s(10),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
