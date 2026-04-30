import 'package:flutter/material.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

import 'package:unity/features/leaderboard/presentation/screens/leaderboard_achievement_screen.dart';

class TopThreePodium extends StatelessWidget {
  final List<LeaderboardMember> topThree;
  final String? currentUserId;

  const TopThreePodium({super.key, required this.topThree, this.currentUserId});

  @override
  Widget build(BuildContext context) {
    // Ensure we have 3 members, fill with dummy if needed for layout
    final first = topThree.length > 0 ? topThree[0] : null;
    final second = topThree.length > 1 ? topThree[1] : null;
    final third = topThree.length > 2 ? topThree[2] : null;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // 2nd Place
          Expanded(
            child: _PodiumItem(
              member: second,
              rank: 2,
              height: 150,
              color: const Color(0xFFC0C0C0),
              isCurrentUser: second?.id == currentUserId,
            ),
          ),
          // 1st Place
          Expanded(
            child: _PodiumItem(
              member: first,
              rank: 1,
              height: 190,
              color: const Color(0xFFFFD700),
              isFirst: true,
              isCurrentUser: first?.id == currentUserId,
            ),
          ),
          // 3rd Place
          Expanded(
            child: _PodiumItem(
              member: third,
              rank: 3,
              height: 130,
              color: const Color(0xFFCD7F32),
              isCurrentUser: third?.id == currentUserId,
            ),
          ),
        ],
      ),
    );
  }
}

class _PodiumItem extends StatelessWidget {
  final LeaderboardMember? member;
  final int rank;
  final double height;
  final Color color;
  final bool isFirst;

  final bool isCurrentUser;

  const _PodiumItem({
    required this.member,
    required this.rank,
    required this.height,
    required this.color,
    this.isFirst = false,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    if (member == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () {
        if (member != null && isCurrentUser) {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) =>
                  LeaderboardAchievementScreen(member: member!),
            ),
          );
        }
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Rank Badge / Wreath
          Stack(
            alignment: Alignment.center,
            children: [
              Icon(
                Icons.workspace_premium,
                color: color,
                size: isFirst ? 64 : 48,
              ),
              Positioned(
                top: isFirst ? 16 : 12,
                child: Text(
                  '$rank',
                  style: AppTypography.captionSmall.bold.withColor(
                    Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Avatar
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(
                colors: [color, color.withOpacity(0.5)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withOpacity(0.3),
                  blurRadius: 15,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: isFirst ? 45 : 35,
              backgroundImage: member?.profilePhotoUrl != null
                  ? NetworkImage(member!.profilePhotoUrl!)
                  : null,
              backgroundColor: AppColor.backgroundSecondary,
              child: member?.profilePhotoUrl == null
                  ? Text(
                      member?.displayName.isNotEmpty == true
                          ? member!.displayName[0]
                          : '?',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: isFirst ? 24 : 18,
                      ),
                    )
                  : null,
            ),
          ),
          const SizedBox(height: 12),
          // Name
          Text(
            member?.displayName ?? 'N/A',
            style: AppTypography.listTitle,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          // Coins
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/coin.png',
                width: 14,
                height: 14,
              ),
              const SizedBox(width: 4),
              Text(
                '${member?.coinsBalance ?? 0}',
                style: const TextStyle(
                  color: AppColor.warning,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
