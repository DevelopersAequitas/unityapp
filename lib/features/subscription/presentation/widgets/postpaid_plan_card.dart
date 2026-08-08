import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Airtel Thanks Style Recharge Plan Card
class PostpaidPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isActive;
  final VoidCallback onViewDetailsTap;
  final VoidCallback onPayTap;

  const PostpaidPlanCard({
    super.key,
    required this.plan,
    required this.isActive,
    required this.onViewDetailsTap,
    required this.onPayTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayPriceText = plan.price == plan.price.roundToDouble()
        ? '₹${plan.price.toInt()}'
        : '₹${plan.price.toStringAsFixed(2)}';

    final is2Year =
        plan.name.toLowerCase().contains('2 year') ||
        plan.name.toLowerCase().contains('2-year') ||
        plan.name.toLowerCase().contains('2year') ||
        plan.code.toLowerCase().contains('2year') ||
        plan.code.toLowerCase().contains('2_year');

    final is1Year =
        plan.name.toLowerCase().contains('1 year') ||
        plan.name.toLowerCase().contains('1-year') ||
        plan.name.toLowerCase().contains('1year') ||
        plan.code.toLowerCase().contains('1year') ||
        plan.code.toLowerCase().contains('1_year') ||
        (!is2Year &&
            (plan.name.toLowerCase().contains('year') ||
                plan.code.toLowerCase().contains('year')));

    final isYearly = is1Year || is2Year;

    String validityText = '1 Month';
    String periodText = 'MONTHLY';
    String tagLabel = 'TRULY UNLIMITED';

    if (is2Year) {
      validityText = '2 Years';
      periodText = '2 YEARS';
      tagLabel = 'BEST VALUE';
    } else if (is1Year) {
      validityText = '1 Year';
      periodText = 'ANNUAL';
      tagLabel = 'POPULAR';
    }

    final primaryColor = AppColor.primary;

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
        border: Border.all(
          color: isActive
              ? Colors.green
              : isYearly
              ? primaryColor.withValues(alpha: 0.5)
              : theme.colorScheme.outlineVariant,
          width: isYearly || isActive ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top tag badge
          if (isYearly || isActive)
            Align(
              alignment: Alignment.topLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: isActive
                      ? Colors.green
                      : (is2Year ? Colors.amber.shade800 : primaryColor),
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(15),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isActive ? Iconsax.tick_circle : Iconsax.star5,
                      color: Colors.white,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      isActive ? 'CURRENT PLAN' : tagLabel,
                      style: AppTypography.captionSmall.bold.copyWith(
                        color: Colors.white,
                        fontSize: 10,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Row: Big Price + Buy Button
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            displayPriceText,
                            style: AppTypography.h2.bold.copyWith(
                              color: AppColor.textHeading,
                              fontSize: 22,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              '($periodText)',
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColor.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),

                    // Airtel-Style Pill Recharge Action Button
                    ElevatedButton(
                      onPressed: isActive ? null : onPayTap,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isActive
                            ? Colors.grey.shade300
                            : primaryColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                      ),
                      child: Text(
                        isActive ? 'Active' : 'Subscribe',
                        style: AppTypography.button.bold.copyWith(
                          fontSize: 14,
                          color: isActive ? Colors.grey.shade600 : Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),
                Divider(height: 1, color: Colors.grey.shade200),
                const SizedBox(height: 14),

                // 2-Column Summary: VALIDITY & SUBSCRIPTION TYPE
                Row(
                  children: [
                    Expanded(
                      child: _buildAirtelDetailItem('VALIDITY', validityText),
                    ),
                    Container(
                      height: 28,
                      width: 1,
                      color: Colors.grey.shade200,
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 16),
                        child: _buildAirtelDetailItem(
                          'SUBSCRIPTION TYPE',
                          'Global Peer',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAirtelDetailItem(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.captionSmall.copyWith(
            color: AppColor.textSecondary,
            fontSize: 9,
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodySmall.bold.copyWith(
            color: AppColor.textHeading,
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
