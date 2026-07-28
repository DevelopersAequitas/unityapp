import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:unity/features/leaderboard/domain/entities/leaderboard_member.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';

class TopMilestoneAchiverCard extends StatelessWidget {
  final LeaderboardMember member;

  const TopMilestoneAchiverCard({super.key, required this.member});

  void _navigateToProfile(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => MemberProfileScreen(memberId: member.id),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final medal = member.coinMedalRank?.toLowerCase() ?? '';
    Color medalColor = AppColor.info;
    IconData medalIcon = Icons.workspace_premium_outlined;

    if (medal.contains('gold')) {
      medalColor = Colors.amber.shade700;
      medalIcon = Icons.emoji_events;
    } else if (medal.contains('silver')) {
      medalColor = Colors.blueGrey;
      medalIcon = Icons.stars;
    } else if (medal.contains('bronze')) {
      medalColor = Colors.brown;
      medalIcon = Icons.military_tech;
    }

    // Rank styling
    Color rankBgColor = AppColor.infoLight;
    Color rankTextColor = AppColor.info;
    if (member.rank == 1) {
      rankBgColor = Colors.amber.shade50;
      rankTextColor = Colors.amber.shade900;
    } else if (member.rank == 2) {
      rankBgColor = Colors.blueGrey.shade50;
      rankTextColor = Colors.blueGrey.shade800;
    } else if (member.rank == 3) {
      rankBgColor = Colors.brown.shade50;
      rankTextColor = Colors.brown.shade800;
    }

    final double screenWidth = MediaQuery.of(context).size.width;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        width: screenWidth,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(color: AppColor.borderLight, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top banner header
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: AppColor.infoLight.withValues(alpha: 0.3),
              child: Row(
                children: [
                  Icon(
                    Icons.star_rounded,
                    size: 16,
                    color: Colors.amber.shade700,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'MILESTONE ACHIEVER OF THE DAY',
                    style: TextStyle(
                      color: AppColor.info,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // User info row
                  InkWell(
                    onTap: () => _navigateToProfile(context),
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        UserStatusAvatar(
                          userId: member.id,
                          avatarUrl: member.profilePhotoUrl ?? '',
                          userName: member.displayName,
                          medalRank: member.coinMedalRank,
                          size: 44,
                          showRank: false,
                          showOnlineStatus: false,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.displayName.toUpperCase(),
                                style: AppTypography.body.copyWith(
                                  color: AppColor.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13.5,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                member.companyName ??
                                    member.cityName ??
                                    'Global Member',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textSecondary,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w500,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Rank Badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: rankBgColor,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'RANK #${member.rank}',
                            style: TextStyle(
                              color: rankTextColor,
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Milestone Banner
                  Container(
                    padding: const EdgeInsets.all(14.0),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundSecondary,
                      borderRadius: BorderRadius.circular(12.0),
                      border: Border.all(
                        color: AppColor.borderLight,
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: medalColor.withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(medalIcon, size: 26, color: medalColor),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                member.coinMilestoneTitle?.toUpperCase() ??
                                    'NEW MILESTONE UNLOCKED',
                                style: TextStyle(
                                  color: AppColor.textHeading,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.0,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                member.coinMilestoneMeaning ??
                                    'Achieved coin milestone rank successfully!',
                                style: TextStyle(
                                  color: AppColor.textSecondary,
                                  fontWeight: FontWeight.w500,
                                  fontSize: 11.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Stats row
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColor.backgroundLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Image.asset(
                                    'assets/coin.png',
                                    width: 26,
                                    height: 26,
                                    fit: BoxFit.contain,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      NumberFormat.compact().format(
                                        member.coinsBalance,
                                      ),
                                      style: TextStyle(
                                        color: AppColor.textHeading,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Coins Earned',
                                style: TextStyle(
                                  color: AppColor.textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: AppColor.backgroundLight,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.person,
                                    size: 16,
                                    color: AppColor.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      NumberFormat.compact().format(
                                        member.lifeImpactedCount,
                                      ),
                                      style: TextStyle(
                                        color: AppColor.textHeading,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 14.5,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                      maxLines: 1,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Lives Impacted',
                                style: TextStyle(
                                  color: AppColor.textSecondary,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // CTA Button
                  PrimaryPillButton(
                    label: 'View Profile',
                    onPressed: () => _navigateToProfile(context),
                    borderRadius: 12,
                    height: 44,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
