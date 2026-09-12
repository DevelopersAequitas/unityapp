import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

/// Recharge Plan Card with Enhanced Current Plan Highlighting
class PostpaidPlanCard extends StatelessWidget {
  final SubscriptionPlan plan;
  final bool isActive;
  final bool isExpiringSoon;
  final VoidCallback? onViewDetailsTap;
  final VoidCallback onPayTap;

  const PostpaidPlanCard({
    super.key,
    required this.plan,
    required this.isActive,
    this.isExpiringSoon = false,
    this.onViewDetailsTap,
    required this.onPayTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final displayPriceText = plan.price == plan.price.roundToDouble()
        ? '₹${plan.price.toInt()}'
        : '₹${plan.price.toStringAsFixed(2)}';

    final nameLower = plan.name.toLowerCase();
    final codeLower = plan.code.toLowerCase();

    final isLifetime = plan.price == 0 ||
        plan.isFree ||
        nameLower.contains('free') ||
        nameLower.contains('lifetime') ||
        nameLower.contains('charter') ||
        nameLower.contains('circle');

    final int months = plan.durationMonths;
    final int years = plan.durationYears ??
        (months >= 12 && months % 12 == 0
            ? months ~/ 12
            : (plan.durationDays >= 365 ? (plan.durationDays / 365).round() : 0));

    final bool isMonthly = !isLifetime &&
        (months == 1 ||
            (months > 0 && months < 12) ||
            nameLower.contains('1 month') ||
            nameLower.contains('1-month') ||
            nameLower.contains('1month') ||
            nameLower.contains('monthly') ||
            nameLower.contains('30 day') ||
            codeLower.contains('month') ||
            codeLower.contains('30d') ||
            (plan.durationDays > 0 && plan.durationDays <= 45));

    final bool is5Year = !isMonthly &&
        (years >= 5 ||
            months >= 60 ||
            nameLower.contains('5 year') ||
            nameLower.contains('5-year') ||
            nameLower.contains('5year') ||
            nameLower.contains('60 month') ||
            nameLower.contains('60-month') ||
            nameLower.contains('60month') ||
            nameLower.contains('legacy') ||
            codeLower.contains('legacy') ||
            codeLower.contains('5year') ||
            codeLower.contains('60m'));

    final bool is2Year = !isMonthly &&
        !is5Year &&
        (years == 2 ||
            months == 24 ||
            nameLower.contains('2 year') ||
            nameLower.contains('2-year') ||
            nameLower.contains('2year') ||
            nameLower.contains('24 month') ||
            nameLower.contains('24-month') ||
            nameLower.contains('24month') ||
            nameLower.contains('growth') ||
            codeLower.contains('growth') ||
            codeLower.contains('2year') ||
            codeLower.contains('2_year') ||
            codeLower.contains('24m'));

    final bool is1Year = !isMonthly &&
        !is5Year &&
        !is2Year &&
        (years == 1 ||
            months == 12 ||
            nameLower.contains('1 year') ||
            nameLower.contains('1-year') ||
            nameLower.contains('1year') ||
            nameLower.contains('12 month') ||
            nameLower.contains('12-month') ||
            nameLower.contains('12month') ||
            nameLower.contains('starter') ||
            codeLower.contains('starter') ||
            codeLower.contains('1year') ||
            codeLower.contains('1_year') ||
            codeLower.contains('12m') ||
            nameLower.contains('year') ||
            codeLower.contains('year') ||
            nameLower.contains('yearly') ||
            nameLower.contains('annual'));

    final isYearly = !isMonthly && (is1Year || is2Year || is5Year || isLifetime);

    String validityText = '1 Month';
    String periodText = 'MONTHLY';
    String tagLabel = 'TRULY UNLIMITED';

    if (isLifetime) {
      validityText = 'Lifetime';
      periodText = 'LIFETIME';
      tagLabel = 'FREE ACCESS';
    } else if (is5Year) {
      validityText = plan.durationText ?? '5 Years';
      periodText = '5 YEARS';
      tagLabel = 'BEST VALUE';
    } else if (is2Year) {
      validityText = plan.durationText ?? '2 Years';
      periodText = '2 YEARS';
      tagLabel = 'BEST VALUE';
    } else if (is1Year) {
      validityText = plan.durationText ?? '1 Year';
      periodText = 'ANNUAL';
      tagLabel = 'POPULAR';
    } else if (isMonthly) {
      validityText = plan.durationText ?? (months > 1 ? '$months Months' : '1 Month');
      periodText = months > 1 ? '$months MONTHS' : 'MONTHLY';
      tagLabel = 'MONTHLY';
    } else {
      validityText = plan.durationText ?? (years > 0 ? '$years Years' : (months > 0 ? '$months Months' : '1 Year'));
      periodText = years > 0 ? '$years YEARS' : 'PRO';
      tagLabel = 'SPECIAL';
    }

    final primaryColor = AppColor.primary;
    const emeraldColor = Color(0xFF10B981);
    const darkEmerald = Color(0xFF059669);

    final cardContent = Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          gradient: isActive
              ? const LinearGradient(
                  colors: [Color(0xFFF0FDF4), Color(0xFFE6F9EE)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : null,
          color: isActive ? null : Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: isActive
                  ? emeraldColor.withValues(alpha: 0.22)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: isActive ? 16 : 10,
              offset: const Offset(0, 4),
            ),
          ],
          border: Border.all(
            color: isActive
                ? emeraldColor
                : isYearly
                    ? primaryColor.withValues(alpha: 0.45)
                    : theme.colorScheme.outlineVariant,
            width: isActive ? 2.2 : (isYearly ? 1.5 : 1),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top tag badge (ACTIVE PLAN / Popular / Best Value)
            if (isYearly || isActive)
              Align(
                alignment: Alignment.topLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 5.5,
                  ),
                  decoration: BoxDecoration(
                    gradient: isActive
                        ? const LinearGradient(
                            colors: [darkEmerald, emeraldColor],
                          )
                        : null,
                    color: isActive
                        ? null
                        : (isLifetime
                            ? Colors.teal
                            : (is5Year
                                ? const Color(0xFF7C3AED)
                                : (is2Year
                                    ? Colors.amber.shade800
                                    : primaryColor))),
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(14),
                      bottomRight: Radius.circular(12),
                    ),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: darkEmerald.withValues(alpha: 0.35),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isActive ? Iconsax.verify5 : Iconsax.star5,
                        color: Colors.white,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        isActive ? 'ACTIVE PLAN' : tagLabel,
                        style: AppTypography.captionSmall.bold.copyWith(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Top Row: Big Price + Buy / Active Button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              displayPriceText,
                              style: AppTypography.h2.bold.copyWith(
                                color: isActive
                                    ? const Color(0xFF0F172A)
                                    : AppColor.textHeading,
                                fontSize: 22,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2.5,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? const Color(0xFFD1FAE5)
                                    : Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                periodText,
                                style: AppTypography.captionSmall.copyWith(
                                  color: isActive
                                      ? const Color(0xFF065F46)
                                      : AppColor.textSecondary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 9.5,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Pill Recharge Action Button
                      if (isActive && !isExpiringSoon)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [darkEmerald, emeraldColor],
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: emeraldColor.withValues(alpha: 0.35),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Iconsax.tick_circle,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                'Active',
                                style: AppTypography.button.bold.copyWith(
                                  fontSize: 13,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ElevatedButton(
                          onPressed: onPayTap,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryColor,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 9,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                          ),
                          child: Text(
                            isActive && isExpiringSoon ? 'Renew' : 'Subscribe',
                            style: AppTypography.button.bold.copyWith(
                              fontSize: 13,
                              color: Colors.white,
                            ),
                          ),
                        ),
                    ],
                  ),

                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: isActive
                        ? const Color(0xFFA7F3D0)
                        : Colors.grey.shade200,
                  ),
                  const SizedBox(height: 12),

                  // 2-Column Summary: VALIDITY & SUBSCRIPTION TYPE
                  Row(
                    children: [
                      Expanded(
                        child: _buildDetailItem(
                          'VALIDITY',
                          validityText,
                          isActive: isActive,
                          icon: Iconsax.calendar_1,
                        ),
                      ),
                      Container(
                        height: 28,
                        width: 1,
                        color: isActive
                            ? const Color(0xFFA7F3D0)
                            : Colors.grey.shade200,
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(left: 16),
                          child: _buildDetailItem(
                            'SUBSCRIPTION TYPE',
                            plan.name
                                .replaceAll(RegExp(r'\s*-\s*\d+\s*Months?'), '')
                                .replaceAll(RegExp(r'\s*-\s*\d+\s*Years?'), '')
                                .replaceAll('Unity Peer', 'Global Peer'),
                            isActive: isActive,
                            icon: Iconsax.shield_tick,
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

    if (onViewDetailsTap != null) {
      return GestureDetector(
        onTap: onViewDetailsTap,
        child: cardContent,
      );
    }
    return cardContent;
  }

  Widget _buildDetailItem(
    String title,
    String value, {
    required bool isActive,
    IconData? icon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null && isActive) ...[
              Icon(
                icon,
                size: 11,
                color: const Color(0xFF059669),
              ),
              const SizedBox(width: 4),
            ],
            Text(
              title,
              style: AppTypography.captionSmall.copyWith(
                color: isActive
                    ? const Color(0xFF065F46).withValues(alpha: 0.8)
                    : AppColor.textSecondary,
                fontSize: 9,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodySmall.bold.copyWith(
            color: isActive
                ? const Color(0xFF064E3B)
                : AppColor.textHeading,
            fontSize: 12,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}

