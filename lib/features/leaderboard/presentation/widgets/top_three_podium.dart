import 'package:flutter/material.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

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

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      height: 240,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          // 2nd Place - Left
          Positioned(
            left: 0,
            bottom: 20,
            child: _PodiumItem(
              member: second,
              rank: 2,
              color: const Color(0xFFC0C0C0),
              isCurrentUser: second?.id == currentUserId,
            ),
          ),

          // 3rd Place - Right
          Positioned(
            right: 0,
            bottom: 20,
            child: _PodiumItem(
              member: third,
              rank: 3,
              color: const Color(0xFFCD7F32),
              isCurrentUser: third?.id == currentUserId,
            ),
          ),

          // 1st Place - Center (Highest and biggest)
          Positioned(
            bottom: 40,
            child: _PodiumItem(
              member: first,
              rank: 1,
              color: const Color(0xFFFFD700),
              isFirst: true,
              isCurrentUser: first?.id == currentUserId,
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
  final Color color;
  final bool isFirst;
  final bool isCurrentUser;

  const _PodiumItem({
    required this.member,
    required this.rank,
    required this.color,
    this.isFirst = false,
    this.isCurrentUser = false,
  });

  @override
  Widget build(BuildContext context) {
    if (member == null) return const SizedBox.shrink();

    final size = isFirst ? 110.0 : 85.0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Rank Badge with Glow
        Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: size + 10,
              height: size + 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.4),
                    blurRadius: 25,
                    spreadRadius: 2,
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [color, color.withOpacity(0.4)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: CircleAvatar(
                radius: size / 2,
                backgroundImage: member?.profilePhotoUrl != null
                    ? NetworkImage(member!.profilePhotoUrl!)
                    : null,
                backgroundColor: Colors.white,
                child: member?.profilePhotoUrl == null
                    ? Text(
                        member?.displayName.isNotEmpty == true
                            ? member!.displayName[0]
                            : '?',
                        style: TextStyle(
                          color: AppColor.primary,
                          fontWeight: FontWeight.w900,
                          fontSize: isFirst ? 32 : 24,
                        ),
                      )
                    : null,
              ),
            ),

            // Rank Number Badge
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Text(
                  '#$rank',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Name and Coins (Minimalist & Clean)
        SizedBox(
          width: 120,
          child: Column(
            children: [
              Text(
                member?.displayName ?? 'N/A',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                  letterSpacing: 0.2,
                ),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.only(
                  left: 0,
                  right: 6,
                  bottom: 2,
                  top: 2,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Image.asset('assets/coin.png', width: 20, height: 20),
                    const SizedBox(width: 0),
                    Text(
                      NumberFormat.decimalPattern(
                        'en_us',
                      ).format(member?.coinsBalance ?? 0),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
