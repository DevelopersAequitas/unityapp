import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/milestone_entity.dart';

class MilestoneProgressHeader extends StatelessWidget {
  final LatestMilestoneEntity latest;

  const MilestoneProgressHeader({
    super.key,
    required this.latest,
  });

  @override
  Widget build(BuildContext context) {
    final current = latest.currentMilestone;
    final next = latest.nextMilestone;
    final coins = latest.currentCoinsBalance;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Coins & Rank Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: Colors.amber,
                    size: 20,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    NumberFormat.decimalPattern().format(coins),
                    style: AppTypography.title.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.w800,
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'Coins',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
              if (current != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${current.medalRank} • ${current.title}',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          // Next Rank Progress Bar
          if (next != null) ...[
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    'Next: ${next.medalRank} (${next.title})',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '${next.progressPercentage.toStringAsFixed(0)}%',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: (next.progressPercentage / 100).clamp(0.0, 1.0),
                backgroundColor: AppColor.borderLight,
                valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                minHeight: 5,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
