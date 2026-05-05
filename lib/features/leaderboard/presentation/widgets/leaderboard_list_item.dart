import 'package:flutter/material.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

class LeaderboardListItem extends StatelessWidget {
  final LeaderboardMember member;

  const LeaderboardListItem({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        border: Border.all(
          color: AppColor.primary.withValues(alpha: 0.05),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          // Rank Indicator
          SizedBox(
            width: 32,
            child: Text(
              '${member.rank}',
              style: TextStyle(
                color: member.rank <= 3
                    ? _getRankColor(member.rank)
                    : AppColor.textSecondary,
                fontWeight: FontWeight.w900,
                fontSize: 18,
                fontFamily: 'Inter',
              ),
            ),
          ),

          // Avatar
          Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: member.rank <= 3
                    ? _getRankColor(member.rank).withValues(alpha: 0.5)
                    : Colors.transparent,
                width: 1.5,
              ),
            ),
            child: CircleAvatar(
              radius: 22,
              backgroundImage: member.profilePhotoUrl != null
                  ? NetworkImage(member.profilePhotoUrl!)
                  : null,
              backgroundColor: AppColor.primary.withValues(alpha: 0.1),
              child: member.profilePhotoUrl == null
                  ? Text(
                      member.displayName.isNotEmpty
                          ? member.displayName[0]
                          : '?',
                      style: AppTypography.button.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(width: 16),

          // Name and Company
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName,
                  style: AppTypography.listTitle.copyWith(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w700,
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
                      letterSpacing: 0.5,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: AppColor.textSecondary.withValues(alpha: 0.6),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),

          // Coins
          Container(
            padding: const EdgeInsets.only(
              left: 0,
              right: 6,
              bottom: 2,
              top: 2,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F9FB),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset('assets/coin.png', width: 30, height: 30),
                // const SizedBox(width: 6),
                Text(
                  NumberFormat.decimalPattern(
                    'en_us',
                  ).format(member.coinsBalance),
                  style: const TextStyle(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getRankColor(int rank) {
    if (rank == 1) return const Color(0xFFFFD700); // Gold
    if (rank == 2) return const Color(0xFFC0C0C0); // Silver
    if (rank == 3) return const Color(0xFFCD7F32); // Bronze
    return AppColor.textTertiary;
  }
}
