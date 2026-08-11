import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/milestone_entity.dart';

class BadgeDetailCard extends StatelessWidget {
  final BadgeDetailEntity badge;

  const BadgeDetailCard({
    super.key,
    required this.badge,
  });

  @override
  Widget build(BuildContext context) {
    final bool isEarned = badge.status.toLowerCase() == 'earned';
    final dateStr = badge.earnedAt != null
        ? DateFormat('MMM d, yyyy').format(badge.earnedAt!)
        : null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      padding: const EdgeInsets.all(14),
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
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: isEarned ? AppColor.primaryUltraLight : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: badge.badgeImageUrl.isNotEmpty
                ? ClipRRect(
                    borderRadius: BorderRadius.circular(26),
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
                    Text(
                      'Progress: ${badge.achievedCount} / ${badge.requiredCount}',
                      style: AppTypography.captionSmall.bold.copyWith(
                        color: AppColor.primary,
                      ),
                    ),
                    if (dateStr != null)
                      Text(
                        dateStr,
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
    );
  }
}
