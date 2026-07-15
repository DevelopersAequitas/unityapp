import 'package:flutter/material.dart';
import 'package:unity/features/subscription/domain/entities/subscription_plan.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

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
    final displayPriceText = plan.price == plan.price.roundToDouble()
        ? '₹${plan.price.toInt()}'
        : '₹${plan.price.toStringAsFixed(2)}';

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: AppColor.shadowLight,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: AppColor.postpaidBorder),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            plan.name.replaceAll('Unity Peer', 'Global Peer'),
            style: AppTypography.bodyMedium.copyWith(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            displayPriceText,
            style: AppTypography.h2.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildPlanFeatureItem('Meetings', 'Unlimited'),
              _buildPlanFeatureItem('Nearby', 'Unlimited'),
              _buildPlanFeatureItem('Connections', 'Unlimited'),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColor.divider),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: OutlinedButton(
                    onPressed: onViewDetailsTap,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColor.textPrimary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: Center(
                      child: Text(
                        'View Details',
                        style: AppTypography.button.copyWith(
                          color: AppColor.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: PrimaryPillButton(
                  label: isActive ? 'Current Plan' : 'Upgrade Now',
                  onPressed: isActive ? null : onPayTap,
                  borderRadius: 20,
                  height: 40,
                  backgroundColor: isActive ? AppColor.buttonDisabled : AppColor.textPrimary,
                  textStyle: AppTypography.button.copyWith(
                    color: isActive ? AppColor.textDisabled : AppColor.textOnPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPlanFeatureItem(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColor.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColor.textPrimary,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
