import 'package:flutter/material.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:intl/intl.dart';

class LeaderboardListItem extends StatelessWidget {
  final LeaderboardMember member;

  const LeaderboardListItem({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Row(
        children: [
          // Rank
          SizedBox(
            width: 30,
            child: Text(
              member.rank.toString(),
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: Colors.black,
              ),
            ),
          ),
          const SizedBox(width: 8),
          // Avatar
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade200, width: 1),
            ),
            child: ClipOval(
              child: member.profilePhotoUrl != null
                  ? Image.network(member.profilePhotoUrl!, fit: BoxFit.cover)
                  : Container(
                      color: Colors.grey.shade100,
                      child: Center(
                        child: Text(
                          member.displayName.isNotEmpty
                              ? member.displayName[0]
                              : '?',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 16),
          // Name and Info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  member.displayName.toUpperCase(),
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                    color: Colors.black,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  (member.companyName ?? member.category ?? 'Ahmedabad, Gujarat, India')
                      .toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          // Points
          Text(
            '${NumberFormat.decimalPattern().format(member.coinsBalance)} pts',
            style: const TextStyle(
              color: Color(0xFF3F51B5), // Deep blue from reference
              fontWeight: FontWeight.w900,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}
