import 'package:flutter/material.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class LeaderboardListItem extends StatelessWidget {
  final LeaderboardMember member;

  const LeaderboardListItem({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(
                  Icons.workspace_premium_outlined,
                  color: _getRankColor(member.rank),
                  size: 32,
                ),
                Text(
                  '${member.rank}',
                  style: AppTypography.captionSmall.bold.withColor(AppColor.textPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          // Avatar
          CircleAvatar(
            radius: 24,
            backgroundImage: member.profilePhotoUrl != null
                ? NetworkImage(member.profilePhotoUrl!)
                : null,
            backgroundColor: AppColor.primary.withOpacity(0.2),
            child: member.profilePhotoUrl == null
                ? Text(
                    member.displayName.isNotEmpty ? member.displayName[0] : '?',
                    style: AppTypography.button.withColor(Colors.white),
                  )
                : null,
          ),
          const SizedBox(width: 16),
          // Name and Company
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName,
                  style: AppTypography.listTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (member.companyName != null && member.companyName!.isNotEmpty)
                  Text(
                    member.companyName!,
                    style: AppTypography.caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
          // Coins
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/coin.png',
                    width: 16,
                    height: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${member.coinsBalance}',
                    style: const TextStyle(
                      color: AppColor.warning,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              if (member.coinMedalRank != null)
                Text(
                  member.coinMedalRank!,
                  style: TextStyle(
                    color: _getRankColor(member.rank),
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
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
