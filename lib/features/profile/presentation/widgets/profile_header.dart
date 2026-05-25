import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

class ProfileHeader extends StatelessWidget {
  final String? coverUrl;
  final String userId;
  final String avatarUrl;
  final String fullName;
  final String? designation;
  final String? companyName;
  final int completionPercentage;
  final String? medalRank;
  final int posts;
  final int connections;
  final int followers;
  final int badges;
  final int referrals;
  final double horizontalPadding;
  final double Function(double) scaleFor;
  final bool isLoadingConnections;
  final bool isOwnProfile;
  final VoidCallback? onEditProfile;
  final VoidCallback? onShareProfile;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onConnectionsTap;
  final String? location;

  const ProfileHeader({
    super.key,
    this.coverUrl,
    required this.userId,
    required this.avatarUrl,
    required this.fullName,
    this.designation,
    this.companyName,
    this.location,
    required this.completionPercentage,
    this.medalRank,
    required this.posts,
    required this.connections,
    required this.followers,
    required this.badges,
    this.referrals = 0,
    required this.horizontalPadding,
    required this.scaleFor,
    this.isLoadingConnections = false,
    this.isOwnProfile = true,
    this.onEditProfile,
    this.onShareProfile,
    this.onAvatarTap,
    this.onFollowersTap,
    this.onConnectionsTap,
  });

  double get _coverBandHeight => scaleFor(100);

  @override
  Widget build(BuildContext context) {
    final double r = scaleFor(45);
    final double ringStroke = scaleFor(4);
    final double ringPad = scaleFor(3);
    final double outerR = r + ringPad + ringStroke;

    final double overlapHeight = outerR * 0.9;
    final double topSpace = _coverBandHeight - overlapHeight;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            // 1. Cover Photo
            _buildCoverLayer(),

            // 2. Avatar, Stats and Info Column
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(height: topSpace),

                  // Avatar and Stats Row
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      // Avatar
                      GestureDetector(
                        onTap: onAvatarTap,
                        child: UserStatusAvatar(
                          userId: userId,
                          avatarUrl: avatarUrl,
                          userName: fullName,
                          completionPercentage: completionPercentage,
                          medalRank: medalRank,
                          size: outerR * 2.2,
                        ),
                      ),
                      SizedBox(width: scaleFor(16)),

                      // Stats Row next to Avatar
                      Expanded(
                        child: Container(
                          margin: EdgeInsets.only(bottom: scaleFor(8)),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              // First Row: Posts, Connections, Followers, Badges
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  _buildStatItem(
                                    'Posts',
                                    NumberFormat.decimalPattern(
                                      'en_us',
                                    ).format(posts),
                                  ),
                                  _buildDivider(),
                                  _buildStatItem(
                                    'Connections',
                                    isLoadingConnections
                                        ? '...'
                                        : NumberFormat.decimalPattern(
                                            'en_us',
                                          ).format(connections),
                                    onTap: onConnectionsTap,
                                  ),
                                  _buildDivider(),
                                  _buildStatItem(
                                    'Followers',
                                    NumberFormat.decimalPattern(
                                      'en_us',
                                    ).format(followers),
                                    onTap: onFollowersTap,
                                  ),
                                  _buildDivider(),
                                  _buildStatItem(
                                    'Badges',
                                    NumberFormat.decimalPattern(
                                      'en_us',
                                    ).format(badges),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  SizedBox(height: scaleFor(12)),

                  // Name, Designation & Location Row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Info Section
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fullName.toUpperCase(),
                              style: AppTypography.h3.copyWith(
                                color: AppColor.textPrimary,

                                fontSize: scaleFor(22),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),

                            // Designation & Company
                            if (designation != null || companyName != null)
                              Padding(
                                padding: EdgeInsets.only(top: scaleFor(2)),
                                child: Text(
                                  _buildDesignationText(),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColor.textTertiary,
                                    fontWeight: FontWeight.w500,
                                    fontSize: scaleFor(16),
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),

                            // Location / City
                            if (location != null && location!.isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(top: scaleFor(4)),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.location_on_outlined,
                                      size: scaleFor(18),
                                      color: AppColor.textTertiary,
                                    ),
                                    SizedBox(width: scaleFor(4)),
                                    Text(
                                      location!,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.textTertiary,
                                        fontWeight: FontWeight.w500,
                                        fontSize: scaleFor(16),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Action Icons on the right
                      if (isOwnProfile) ...[
                        SizedBox(width: scaleFor(12)),
                        Row(
                          children: [
                            _buildIconButton(
                              icon: Iconsax.edit,
                              onTap: onEditProfile ?? () {},
                              color: AppColor.primary,
                              isPrimary: true,
                            ),
                            SizedBox(width: scaleFor(10)),
                            _buildIconButton(
                              icon: Icons.share_outlined,
                              onTap: onShareProfile ?? () {},
                              color: AppColor.textPrimary,
                              isPrimary: false,
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    required bool isPrimary,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        child: Container(
          padding: EdgeInsets.all(scaleFor(10)),
          decoration: BoxDecoration(
            color: isPrimary
                ? AppColor.primary.withValues(alpha: 0.1)
                : Colors.grey.shade100,
            borderRadius: BorderRadius.circular(scaleFor(12)),
          ),
          child: Icon(
            icon,
            size: scaleFor(24),
            color: isPrimary ? AppColor.primary : AppColor.textPrimary,
          ),
        ),
      ),
    );
  }

  String _buildDesignationText() {
    if (designation != null && companyName != null) {
      return '$designation at $companyName';
    }
    return designation ?? companyName ?? '';
  }

  Widget _buildDivider() {
    return Container(
      height: scaleFor(20),
      width: 1,
      color: Colors.grey.shade200,
    );
  }

  Widget _buildStatItem(String label, String value, {VoidCallback? onTap}) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: scaleFor(2),
          vertical: scaleFor(8),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: AppTypography.bodyLarge.copyWith(
                color: AppColor.textHeading,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColor.textSecondary,
                fontSize: scaleFor(10),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCoverLayer() {
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      if (coverUrl!.startsWith('http')) {
        return Image.network(
          coverUrl!,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          width: double.infinity,
          height: _coverBandHeight,
          errorBuilder: (_, _, _) => _buildPlaceholder(),
        );
      } else {
        return Image.asset(
          coverUrl!,
          fit: BoxFit.cover,
          alignment: Alignment.center,
          width: double.infinity,
          height: _coverBandHeight,
          errorBuilder: (_, __, ___) => _buildPlaceholder(),
        );
      }
    }
    return _buildPlaceholder();
  }

  Widget _buildPlaceholder() {
    return Container(
      height: _coverBandHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColor.primary.withValues(alpha: 0.2),
            AppColor.secondary.withValues(alpha: 0.2),
          ],
        ),
      ),
      child: Center(
        child: Opacity(
          opacity: 0.1,
          child: Image.asset(
            'assets/circlelogo.png',
            width: scaleFor(100),
            errorBuilder: (_, __, ___) => const Icon(Icons.image, size: 48),
          ),
        ),
      ),
    );
  }
}
