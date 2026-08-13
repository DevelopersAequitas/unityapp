import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/milestone_entity.dart';

class MilestoneHistoryCard extends StatelessWidget {
  final MilestoneItemEntity item;

  const MilestoneHistoryCard({
    super.key,
    required this.item,
  });

  Color _getBadgeColor(String rank) {
    switch (rank.toLowerCase()) {
      case 'bronze':
        return const Color(0xFFCD7F32);
      case 'silver':
        return const Color(0xFF9E9E9E);
      case 'gold':
        return const Color(0xFFFFB800);
      case 'platinum':
        return const Color(0xFF00BCD4);
      case 'diamond':
        return const Color(0xFF3F51B5);
      default:
        return AppColor.primary;
    }
  }

  void _openFullView(BuildContext context, Color badgeColor, String? dateStr) {
    final String shareMessage = 'Honored to achieve the "${item.title}" (${item.medalRank.toUpperCase()} Rank) Recognition on ${AppEnvironment.appName}! 🌟\n\n'
        '"Peers are Partners in Business and Friends in Life."\n\n'
        'Connect with us: https://${AppEnvironment.appDomain}\n\n'
        '#PeersGlobal #UnityApp #CommunityOfCollaboration #PeerCollaboration';

    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  Icons.emoji_events_rounded,
                  color: badgeColor,
                  size: 48,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                item.title,
                style: AppTypography.title.bold,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${item.medalRank.toUpperCase()} RANK',
                  style: AppTypography.captionSmall.bold.copyWith(
                    color: badgeColor,
                  ),
                ),
              ),
              if (item.meaning.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  item.meaning,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColor.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColor.backgroundLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Required Balance',
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                    Text(
                      '${NumberFormat.decimalPattern().format(item.threshold)} Coins',
                      style: AppTypography.captionSmall.bold.copyWith(
                        color: AppColor.primary,
                      ),
                    ),
                  ],
                ),
              ),
              if (dateStr != null) ...[
                const SizedBox(height: 8),
                Text(
                  'Unlocked: $dateStr',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        SharePlus.instance.share(
                          ShareParams(text: shareMessage),
                        );
                      },
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text('Share Rank'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: badgeColor,
                        side: BorderSide(
                          color: badgeColor.withValues(alpha: 0.5),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColor.textSecondary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Close'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = _getBadgeColor(item.medalRank);
    final dateStr = item.achievedAt != null
        ? DateFormat('MMM d, yyyy').format(item.achievedAt!)
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: () => _openFullView(context, badgeColor, dateStr),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.emoji_events_rounded,
                    color: badgeColor,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              item.title,
                              style: AppTypography.title.copyWith(
                                color: AppColor.textPrimary,
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: badgeColor.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              item.medalRank,
                              style: AppTypography.captionSmall.copyWith(
                                color: badgeColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (item.meaning.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.meaning,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '${NumberFormat.decimalPattern().format(item.threshold)} Coins',
                            style: AppTypography.caption.copyWith(
                              color: AppColor.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (dateStr != null)
                            Text(
                              'Unlocked: $dateStr',
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColor.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
