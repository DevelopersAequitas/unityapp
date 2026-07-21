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
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Coins Balance Row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColor.warning.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.monetization_on_rounded,
                  color: AppColor.warning,
                  size: 24,
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    NumberFormat.decimalPattern().format(coins),
                    style: AppTypography.headingLarge.copyWith(
                      color: AppColor.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Current Coins Balance',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              if (current != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColor.primary.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    current.medalRank,
                    style: AppTypography.caption.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),

          if (current != null) ...[
            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Text(
              current.title,
              style: AppTypography.title.copyWith(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (current.meaning.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                current.meaning,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textSecondary,
                  height: 1.35,
                ),
              ),
            ],
          ],

          // Next Milestone Progress
          if (next != null) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColor.backgroundLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Next Rank: ${next.medalRank} (${next.title})',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '${next.progressPercentage.toStringAsFixed(0)}%',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: (next.progressPercentage / 100).clamp(0.0, 1.0),
                      backgroundColor: AppColor.borderLight,
                      valueColor: AlwaysStoppedAnimation<Color>(AppColor.primary),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${NumberFormat.decimalPattern().format(next.coinsNeeded)} coins needed to unlock next rank',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColor.textSecondary,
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
