import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/full_screen_image_viewer.dart';
import '../../domain/entities/milestone_entity.dart';

class BadgeDetailCard extends StatelessWidget {
  final BadgeDetailEntity badge;

  const BadgeDetailCard({
    super.key,
    required this.badge,
  });

  void _openFullView(BuildContext context, String heroTag, bool isEarned, String? dateStr) {
    final String shareMessage = 'Honored to achieve the "${badge.title}" Recognition Badge on ${AppEnvironment.appName}! 🌟\n\n'
        '"Peers are Partners in Business and Friends in Life."\n\n'
        'Connect with us: https://${AppEnvironment.appDomain}\n\n'
        '#PeersGlobal #UnityApp #CommunityOfCollaboration #PeerCollaboration';

    if (badge.badgeImageUrl.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => FullScreenImageViewer(
            imageUrl: badge.badgeImageUrl,
            heroTag: heroTag,
            showShareAndSave: true,
            title: badge.title,
            customShareText: shareMessage,
            shareUrl: badge.badgeImageUrl.isNotEmpty ? badge.badgeImageUrl : 'https://${AppEnvironment.appDomain}',
          ),
        ),
      );
    } else {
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
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    color: isEarned ? AppColor.primaryUltraLight : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Icon(
                    Icons.workspace_premium_rounded,
                    color: isEarned ? AppColor.primary : Colors.grey,
                    size: 52,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  badge.title,
                  style: AppTypography.title.bold,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isEarned
                        ? Colors.green.withValues(alpha: 0.1)
                        : Colors.grey.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    isEarned ? 'EARNED BADGE' : 'LOCKED BADGE',
                    style: AppTypography.captionSmall.bold.copyWith(
                      color: isEarned ? Colors.green.shade700 : Colors.grey.shade600,
                    ),
                  ),
                ),
                if (badge.description.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    badge.description,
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
                        'Progress',
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColor.textSecondary,
                        ),
                      ),
                      Text(
                        '${badge.achievedCount} / ${badge.requiredCount}',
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
                    'Earned: $dateStr',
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
                        label: const Text('Share Badge'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColor.primary,
                          side: BorderSide(
                            color: AppColor.primary.withValues(alpha: 0.5),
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
  }

  @override
  Widget build(BuildContext context) {
    final bool isEarned = badge.status.toLowerCase() == 'earned';
    final dateStr = badge.earnedAt != null
        ? DateFormat('MMM d, yyyy').format(badge.earnedAt!)
        : null;
    final String heroTag = 'badge_img_${badge.badgeId}_${badge.title}';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isEarned ? AppColor.primary.withValues(alpha: 0.3) : AppColor.borderLight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => _openFullView(context, heroTag, isEarned, dateStr),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: isEarned ? AppColor.primaryUltraLight : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: badge.badgeImageUrl.isNotEmpty
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Hero(
                            tag: heroTag,
                            child: Image.network(
                              badge.badgeImageUrl,
                              width: 52,
                              height: 52,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) => Icon(
                                Icons.workspace_premium_rounded,
                                color: isEarned ? AppColor.primary : Colors.grey,
                                size: 28,
                              ),
                            ),
                          ),
                        )
                      : Icon(
                          Icons.workspace_premium_rounded,
                          color: isEarned ? AppColor.primary : Colors.grey,
                          size: 28,
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              badge.title,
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
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: isEarned
                                  ? Colors.green.withValues(alpha: 0.1)
                                  : Colors.grey.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              isEarned ? 'EARNED' : 'LOCKED',
                              style: AppTypography.captionSmall.copyWith(
                                color: isEarned ? Colors.green.shade700 : Colors.grey.shade600,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (badge.description.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          badge.description,
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              'Progress: ${badge.achievedCount} / ${badge.requiredCount}',
                              style: AppTypography.captionSmall.bold.copyWith(
                                color: AppColor.primary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (dateStr != null) ...[
                            const SizedBox(width: 8),
                            Text(
                              dateStr,
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColor.textSecondary,
                              ),
                            ),
                          ],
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
