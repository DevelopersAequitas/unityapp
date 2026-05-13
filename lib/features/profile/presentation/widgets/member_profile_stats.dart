import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/widgets/profile_info_row.dart';

class MemberProfileStats extends StatelessWidget {
  final ProfileEntity member;
  final int? postsCount;
  final VoidCallback? onFollowersTap;

  const MemberProfileStats({
    super.key,
    required this.member,
    this.postsCount,
    this.onFollowersTap,
  });

  @override
  Widget build(BuildContext context) {
    // Only show stats that are > 0
    final hasConnections = member.connectionsCount > 0;
    final hasFollowers = member.followersCount > 0;
    final hasMeetings = member.meetingsDoneCount > 0;
    final hasPosts = (postsCount ?? 0) > 0;
    final hasRank = member.medalRank != null && member.medalRank!.isNotEmpty;

    if (!hasConnections && !hasFollowers && !hasMeetings && !hasRank && !hasPosts) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (hasConnections)
          ProfileInfoRow(
            icon: Icons.people_outline,
            value: '${member.connectionsCount} Connections',
            showDivider: hasFollowers || hasMeetings || hasRank || hasPosts,
          ),
        if (hasPosts)
          ProfileInfoRow(
            icon: Icons.grid_view_outlined,
            value: '$postsCount Posts',
            showDivider: hasFollowers || hasMeetings || hasRank,
          ),
        if (hasFollowers)
          ProfileInfoRow(
            icon: Icons.person_add_outlined,
            value: '${member.followersCount} Followers',
            showDivider: hasMeetings || hasRank,
            onTap: onFollowersTap,
          ),
        if (hasMeetings)
          ProfileInfoRow(
            icon: Icons.event_available_outlined,
            value: '${member.meetingsDoneCount} Meetings Done',
            showDivider: hasRank,
          ),
        if (hasRank)
          ProfileInfoRow(
            icon: Icons.workspace_premium_outlined,
            value: '${member.medalRank} Rank',
          ),
        
        const SizedBox(height: 16),
        Divider(height: 1, thickness: 1, color: Colors.grey.shade300),
        const SizedBox(height: 16),
      ],
    );
  }
}
