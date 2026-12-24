import 'package:unity_app/core/widgets/activity_type_icon.dart';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/last_month_activity_entity.dart';

class ActivityMetricGrid extends StatelessWidget {
  final LastMonthActivityEntity activity;

  const ActivityMetricGrid({super.key, required this.activity});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final dealsRecAmt = (activity.dealsReceivedAmount ?? 0.0) > 0
        ? LastMonthActivityEntity.formatCurrency(
            activity.dealsReceivedAmount ?? 0.0,
          )
        : '';
    final dealsGivAmt = (activity.dealsGivenAmount ?? 0.0) > 0
        ? LastMonthActivityEntity.formatCurrency(
            activity.dealsGivenAmount ?? 0.0,
          )
        : '';

    final metrics = [
      {
        'title': 'P2P Meetings',
        'val': '${activity.p2pMeetings}',
        'amount': '',
        'icon': 'p2p_meeting',
        'color': AppColor.primaryBlue,
      },
      {
        'title': 'Deals Received',
        'val': '${activity.dealsReceived}',
        'amount': dealsRecAmt,
        'icon': 'business_deal',
        'color': AppColor.success,
      },
      {
        'title': 'Deals Given',
        'val': '${activity.dealsGiven}',
        'amount': dealsGivAmt,
        'icon': 'business_deal',
        'color': const Color(0xFFF59E0B),
      },
      {
        'title': 'Referrals Given',
        'val': '${activity.referralsGiven}',
        'amount': '',
        'icon': 'referral',
        'color': const Color(0xFF8B5CF6),
      },
      {
        'title': 'Testimonials',
        'val': '${activity.testimonials}',
        'amount': '',
        'icon': 'testimonial',
        'color': const Color(0xFFEC4899),
      },
      {
        'title': 'Visitors',
        'val': '${activity.visitors}',
        'amount': '',
        'icon': 'register_visitor',
        'color': const Color(0xFF06B6D4),
      },
    ];

    Widget buildCell(Map<String, dynamic> m) {
      final iconColor = m['color'] as Color;
      final amountText = m['amount'] as String;

      return Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(1.5),
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: ActivityTypeIcon(m['icon'] as String),
              ),
              const SizedBox(width: 4),
              Text(
                m['val'] as String,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColor.darkTextPrimary
                      : AppColor.lightTextPrimary,
                  fontSize: 13.5,
                ),
              ),
              if (amountText.isNotEmpty) ...[
                const SizedBox(width: 3.5),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 1,
                  ),
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: Text(
                    amountText,
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w700,
                      color: iconColor,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 2.5),
          Text(
            m['title'] as String,
            style: AppTypography.labelSmall.copyWith(
              color: isDark
                  ? AppColor.darkTextSecondary
                  : AppColor.lightTextSecondary,
              fontSize: 9.5,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    Widget buildVerticalDivider() {
      return Container(
        height: 24,
        width: 0.7,
        color: (isDark ? AppColor.darkBorder : AppColor.lightBorder).withValues(
          alpha: 0.6,
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.lightSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.8,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: buildCell(metrics[0])),
              buildVerticalDivider(),
              Expanded(child: buildCell(metrics[1])),
              buildVerticalDivider(),
              Expanded(child: buildCell(metrics[2])),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 7),
            child: Divider(
              height: 1,
              thickness: 0.6,
              color: (isDark ? AppColor.darkBorder : AppColor.lightBorder)
                  .withValues(alpha: 0.6),
            ),
          ),
          Row(
            children: [
              Expanded(child: buildCell(metrics[3])),
              buildVerticalDivider(),
              Expanded(child: buildCell(metrics[4])),
              buildVerticalDivider(),
              Expanded(child: buildCell(metrics[5])),
            ],
          ),
        ],
      ),
    );
  }
}
