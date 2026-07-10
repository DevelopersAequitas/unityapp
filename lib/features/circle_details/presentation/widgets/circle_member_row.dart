import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/features/profile/presentation/screens/profile_screen.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_bloc.dart';
import 'package:unity/features/peers/presentation/bloc/peers_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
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
          child: Material(
            color: Colors.transparent,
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
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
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
                if (member.designation != null &&
                    member.designation!.isNotEmpty)
                  member.designation!,
                if (member.companyName != null &&
                    member.companyName!.isNotEmpty)
                  member.companyName!,
              ].join(' • ');

              return ListTile(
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
                  String? currentUserId;
                  try {
                    final peersState = context.read<PeersBloc>().state;
                    if (peersState is PeersLoaded) {
                      currentUserId = peersState.currentUserId;
                    }
                  } catch (_) {}
                  try {
                    if (currentUserId == null) {
                      final profileState = context.read<ProfileBloc>().state;
                      if (profileState is ProfileSuccess) {
                        currentUserId = profileState.profile.id;
                      }
                    }
                  } catch (_) {}

                  if (currentUserId != null && member.id == currentUserId) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const ProfileScreen(isOwnProfile: true),
                      ),
                    );
                  } else {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            MemberProfileScreen(memberId: member.id),
                      ),
                    );
                  }
                },
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 0,
                ),
                leading: UserStatusAvatar(
                  userId: member.id,
                  avatarUrl: member.avatar,
                  userName: member.name,
                  size: 44,
                  showRank: false,
                ),
                title: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        member.name.toUpperCase(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: AppColor.textPrimary,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (member.lifeImpactedCount != null) ...[
                      const Icon(
                        Icons.person,
                        color: AppColor.primary,
                        size: 16,
                      ),
                      const SizedBox(width: 2),

                      Text(
                        '${member.lifeImpactedCount}',
                        style: const TextStyle(
                          fontSize: 13,
                          // fontWeight: FontWeight.bold,
                          color: AppColor.primary,
                        ),
                      ),
                    ],
                  ],
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (subtitleText.isNotEmpty)
                        Text(
                          subtitleText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontWeight: FontWeight.w500,
                            fontSize: 14,
                          ),
                        ),
                      if (subtitleText.isNotEmpty &&
                          ((member.category != null &&
                                  member.category!.isNotEmpty) ||
                              (member.city != null && member.city!.isNotEmpty)))
                        const SizedBox(height: 2),
                      if (member.category != null &&
                          member.category!.isNotEmpty)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.category!
                                    .split('\n')
                                    .map((path) => path
                                        .split(RegExp(r'\s*>\s*'))
                                        .last
                                        .trim())
                                    .where((s) => s.isNotEmpty)
                                    .join(' | '),
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColor.textSecondary,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if (member.category != null &&
                          member.category!.isNotEmpty &&
                          member.city != null &&
                          member.city!.isNotEmpty)
                        const SizedBox(height: 2),
                      if (member.city != null && member.city!.isNotEmpty)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                member.city!,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: AppColor.textSecondary,
                                  fontSize: 13,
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
      ),
    );
  }
}
