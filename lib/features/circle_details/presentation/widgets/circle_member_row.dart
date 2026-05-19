import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import '../../../circles/presentation/screens/circle_members_screen.dart';
import '../../domain/entities/circle_details_entity.dart';

class CircleMembersAvatarRow extends StatelessWidget {
  final String circleId;
  final List<CircleMemberEntity> members;
  final int totalCount;
  final bool isJoined;
  final double avatarSize;

  const CircleMembersAvatarRow({
    super.key,
    required this.circleId,
    required this.members,
    required this.totalCount,
    required this.isJoined,
    required this.avatarSize,
  });

  @override
  Widget build(BuildContext context) {
    const maxVisible = 5;
    final hasMore = totalCount > maxVisible;
    final count = (hasMore ? maxVisible : members.length).clamp(
      0,
      members.length,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColor.cardBorder.withValues(alpha: 0.5),
              width: 1.5,
            ),
          ),
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: count + (hasMore ? 1 : 0),
            separatorBuilder: (context, index) => Divider(
              height: 1,
              color: AppColor.cardBorder.withValues(alpha: 0.5),
            ),
            itemBuilder: (context, index) {
              if (hasMore && index == maxVisible) {
                final remaining = totalCount - maxVisible;
                return ListTile(
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => CircleMembersScreen(
                          circleId: circleId,
                          isJoined: isJoined,
                        ),
                      ),
                    );
                  },
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  title: Text(
                    'View $remaining more members',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 16,
                    color: AppColor.primary,
                  ),
                );
              }
              final member = members[index];
              final subtitleText = [
                if (member.designation != null && member.designation!.isNotEmpty) member.designation!,
                if (member.companyName != null && member.companyName!.isNotEmpty) member.companyName!,
              ].join(' • ');

              return ListTile(
                onTap: () {
                  if (!isJoined) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Join the circle to view member profiles.'),
                        backgroundColor: AppColor.buttonbackgroundcolor,
                      ),
                    );
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => MemberProfileScreen(memberId: member.id),
                    ),
                  );
                },
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: UserStatusAvatar(
                  userId: member.id,
                  avatarUrl: member.avatar,
                  userName: member.name,
                  size: 44,
                  showRank: false,
                ),
                title: Text(
                  member.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColor.textHeading,
                  ),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitleText.isNotEmpty)
                        Text(
                          subtitleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      if (subtitleText.isNotEmpty && ((member.category != null && member.category!.isNotEmpty) || (member.city != null && member.city!.isNotEmpty)))
                        const SizedBox(height: 2),
                      if (member.category != null && member.category!.isNotEmpty)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.category!.replaceAll('\n', ' | '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (member.category != null && member.category!.isNotEmpty && member.city != null && member.city!.isNotEmpty)
                        const SizedBox(height: 2),
                      if (member.city != null && member.city!.isNotEmpty)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.city!,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                trailing: const Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColor.textSecondary,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
