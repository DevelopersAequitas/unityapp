import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/coin_icon.dart';
import 'package:unity/services/app_config_service.dart';

class ProfileStrengthCard extends StatelessWidget {
  final int completionPercentage;
  final int personalPct;
  final int businessPct;
  final int interestsPct;
  final int privacyPct;

  const ProfileStrengthCard({
    super.key,
    required this.completionPercentage,
    required this.personalPct,
    required this.businessPct,
    required this.interestsPct,
    required this.privacyPct,
  });

  @override
  Widget build(BuildContext context) {
    final pct = completionPercentage.clamp(0, 100);
    final t = pct / 100.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 13.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight.withValues(alpha: 0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Profile strength',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                '$pct%',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          LayoutBuilder(
            builder: (context, c) {
              final h = 10.0;
              final w = (c.maxWidth * t).clamp(0.0, c.maxWidth);
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: c.maxWidth,
                    height: h,
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  if (w > 0)
                    Container(
                      width: w,
                      height: h,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(999),
                        gradient: LinearGradient(
                          colors: [
                            AppColor.primaryDark,
                            AppColor.primary,
                            AppColor.primaryLight,
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 12.0),
          Text(
            'Complete your profile to help peers find and collaborate with you',
            style: AppTypography.caption.copyWith(
              color: AppColor.textSecondary,
              height: 1.35,
            ),
          ),
          if (AppConfigService.instance.isFeatureEnabled('coins_wallet') ||
              AppConfigService.instance.isFeatureEnabled('claim_coins') ||
              AppConfigService.instance.isFeatureEnabled('coins')) ...[
            const SizedBox(height: 11.0),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CoinIcon(size: 20),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Text(
                      'Complete 100% to earn 1,000 ${AppConfigService.instance.translate('coins', 'Peers Global Coins')}',
                      style: AppTypography.caption.copyWith(
                        color: AppColor.primaryDark,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
