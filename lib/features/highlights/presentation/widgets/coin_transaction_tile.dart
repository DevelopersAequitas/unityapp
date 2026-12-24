import 'package:flutter/material.dart';
import '../../../../core/widgets/activity_type_icon.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/utils/app_date_formatter.dart';
import '../../domain/entities/coin_wallet_entity.dart';
import 'activity_display_text.dart';

class CoinTransactionTile extends StatelessWidget {
  final CoinTransactionEntity transaction;

  const CoinTransactionTile({super.key, required this.transaction});

  String get _iconType {
    for (final value in [transaction.activityType, transaction.title]) {
      final key = value.toLowerCase().replaceAll(RegExp('[^a-z0-9]+'), '_');
      if (key.startsWith('p2p')) return 'p2p_meeting';
      if (key.contains('business_deal')) return 'business_deal';
      if (key.contains('speed_networking') ||
          key.contains('speed_collaboration')) {
        return 'speed_networking';
      }
      if (key.contains('testimonial')) return 'testimonial';
      if (key.contains('referral')) return 'referral';
      if (key.contains('visitor')) return 'register_visitor';
      if (key.contains('life_impact')) return 'life_impact';
    }
    return 'coins_stack';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isEarned = transaction.type == 'earned';

    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isDark ? AppColor.darkSurface : AppColor.lightSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColor.darkBorder : AppColor.lightBorder,
          width: 0.6,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: isEarned
                  ? AppColor.success.withValues(alpha: 0.1)
                  : AppColor.error.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(7),
            ),
            child: ActivityTypeIcon(_iconType, size: 28),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  activityDisplayText(transaction.title),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (transaction.description.isNotEmpty) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    activityDisplayText(transaction.description),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                if (transaction.date.isNotEmpty) ...[
                  const SizedBox(height: 1.5),
                  Text(
                    AppDateFormatter.format(transaction.date),
                    style: TextStyle(
                      fontSize: 9.5,
                      color: isDark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isEarned ? '+' : '-'}${transaction.amount}',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: isEarned ? const Color(0xFF059669) : AppColor.error,
            ),
          ),
        ],
      ),
    );
  }
}
