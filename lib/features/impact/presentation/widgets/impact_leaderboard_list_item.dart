import 'package:flutter/material.dart';
import 'package:unity/features/impact/domain/entities/impact_member.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

class ImpactLeaderboardListItem extends StatelessWidget {
  final ImpactMember member;

  const ImpactLeaderboardListItem({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColor.borderLight, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 35,
            child: Text(
              '${member.rank}',
              style: const TextStyle(
                color: AppColor.textPrimary,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
          ),

          // Avatar
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: AppColor.primary.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: CircleAvatar(
              radius: 24,
              backgroundImage: member.profilePhotoUrl != null
                  ? NetworkImage(member.profilePhotoUrl!)
                  : null,
              backgroundColor: AppColor.backgroundSecondary,
              child: member.profilePhotoUrl == null
                  ? Text(
                      member.displayName.isNotEmpty == true
                          ? member.displayName[0]
                          : '?',
                      style: const TextStyle(
                        color: AppColor.textPrimary,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 16),

          // Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName,
                  style: AppTypography.title.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColor.textHeading,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (member.companyName != null &&
                    member.companyName!.isNotEmpty)
                  Text(
                    member.companyName!.toUpperCase(),
                    style: AppTypography.caption.copyWith(
                      color: AppColor.textSecondary,
                      fontWeight: FontWeight.w700,
                      fontSize: 10,
                      letterSpacing: 0.5,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // Impact Score
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                Text(
                  NumberFormat.decimalPattern(
                    'en_us',
                  ).format(member.lifeImpactedCount),
                  style: const TextStyle(
                    color: AppColor.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const Text(
                  'IMPACT',
                  style: TextStyle(
                    color: AppColor.primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 8,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
