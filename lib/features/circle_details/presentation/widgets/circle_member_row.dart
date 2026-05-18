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
    const maxVisible = 9;
    final hasMore = totalCount > maxVisible;
    final count = (hasMore ? maxVisible + 1 : members.length).clamp(
      0,
      members.length + 1,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColor.cardBorder.withValues(alpha: 0.5),
              width: 1.5,
            ),
            // boxShadow: [
            //   BoxShadow(
            //     color: Colors.black.withValues(alpha: 0.05),
            //     blurRadius: 20,
            //     offset: const Offset(0, 10),
            //   ),
            // ],
          ),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 5,
              crossAxisSpacing: 16,
              mainAxisSpacing: 8,
              childAspectRatio:
                  0.5, // Further reduced to 0.6 to ensure no overflow on any device scale
            ),
            itemCount: count,
            itemBuilder: (context, index) {
              if (hasMore && index == maxVisible) {
                final remaining = totalCount - maxVisible;
                return Center(
                  child: GestureDetector(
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
                    child: Column(
                      children: [
                        Container(
                          width: avatarSize,
                          height: avatarSize,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColor.primary.withValues(alpha: 0.15),
                                AppColor.primaryLight.withValues(alpha: 0.15),
                              ],
                            ),
                            border: Border.all(
                              color: AppColor.primary.withValues(alpha: 0.3),
                              width: 1.5,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              '+$remaining',
                              style: AppTypography.label.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColor.primary,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'More',
                          style: AppTypography.labelSmall.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: AppColor.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final member = members[index];
              return GestureDetector(
                onTap: () {
                  if (!isJoined) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Join the circle to view member profiles.',
                        ),
                        backgroundColor: AppColor.buttonbackgroundcolor,
                      ),
                    );
                    return;
                  }
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) =>
                          MemberProfileScreen(memberId: member.id),
                    ),
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColor.primary,
                            AppColor.primary.withValues(alpha: 0.7),
                          ],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColor.primary.withValues(alpha: 0.2),
                            blurRadius: 8,
                            offset: const Offset(0, 3),
                          ),
                        ],
                      ),
                      child: UserStatusAvatar(
                        userId: member.id,
                        avatarUrl: member.avatar,
                        userName: member.name,
                        size: avatarSize - 4,
                        showRank: false,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      member.name.split(' ')[0],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: AppTypography.labelSmall.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColor.textHeading,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
