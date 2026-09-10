import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/widgets/user_status_avatar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';

import 'package:unity/services/app_config_service.dart';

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
  final int coinsBalance;
  final int lifeImpactedCount;
  final int referrals;
  final int p2pMeetings;
  final int businessDeals;
  final int testimonials;
  final double horizontalPadding;
  final double Function(double) scaleFor;
  final bool isLoadingConnections;
  final bool isOwnProfile;
  final VoidCallback? onEditProfile;
  final VoidCallback? onShareProfile;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onFollowersTap;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onLivesImpactTap;
  final VoidCallback? onCoinsTap;
  final VoidCallback? onBadgesTap;
  final VoidCallback? onP2pMeetingsTap;
  final VoidCallback? onReferralsTap;
  final VoidCallback? onBusinessDealsTap;
  final VoidCallback? onTestimonialsTap;
  final String? location;
  final String? city;
  final String? state;
  final String? country;
  final String? timezone;
  final String? category;
  final String? membershipStatus;
  final bool isVerifiedPeer;

  const ProfileHeader({
    super.key,
    this.coverUrl,
    required this.userId,
    required this.avatarUrl,
    required this.fullName,
    this.designation,
    this.companyName,
    this.category,
    this.location,
    this.city,
    this.state,
    this.country,
    this.timezone,
    required this.completionPercentage,
    this.medalRank,
    required this.posts,
    required this.connections,
    required this.followers,
    required this.badges,
    this.coinsBalance = 0,
    this.lifeImpactedCount = 0,
    this.referrals = 0,
    this.p2pMeetings = 0,
    this.businessDeals = 0,
    this.testimonials = 0,
    required this.horizontalPadding,
    required this.scaleFor,
    this.isLoadingConnections = false,
    this.isOwnProfile = true,
    this.onEditProfile,
    this.onShareProfile,
    this.onAvatarTap,
    this.onFollowersTap,
    this.onConnectionsTap,
    this.onLivesImpactTap,
    this.onCoinsTap,
    this.onBadgesTap,
    this.onP2pMeetingsTap,
    this.onReferralsTap,
    this.onBusinessDealsTap,
    this.onTestimonialsTap,
    this.membershipStatus,
    this.isVerifiedPeer = false,
  });

  double get _coverBandHeight => scaleFor(165);

  @override
  Widget build(BuildContext context) {
    final double avatarSize = scaleFor(100);

    final List<Widget> row1Items = [];
    if (AppConfigService.instance.isFeatureEnabled('impact_score')) {
      row1Items.add(
        _buildStatItem(
          AppConfigService.instance.translate(
            'lives_impacted',
            lifeImpactedCount == 1 ? 'Life Impacted' : 'Lives Impacted',
          ),
          NumberFormat.compact().format(lifeImpactedCount),
          onLivesImpactTap,
        ),
      );
    }
    if (AppConfigService.instance.isFeatureEnabled('connections') ||
        AppConfigService.instance.isFeatureEnabled('peers')) {
      row1Items.add(
        _buildStatItem(
          AppConfigService.instance.translate('connections', 'Connections'),
          isLoadingConnections
              ? '...'
              : NumberFormat.compact().format(connections),
          onConnectionsTap,
        ),
      );
    }
    if (AppConfigService.instance.isFeatureEnabled('followers')) {
      row1Items.add(
        _buildStatItem(
          AppConfigService.instance.translate('followers', 'Followers'),
          NumberFormat.compact().format(followers),
          onFollowersTap,
        ),
      );
    }
    if (AppConfigService.instance.isFeatureEnabled('coins_wallet') ||
        AppConfigService.instance.isFeatureEnabled('claim_coins')) {
      row1Items.add(
        _buildStatItem(
          AppConfigService.instance.translate('coins', 'Coins'),
          NumberFormat.compact().format(coinsBalance),
          onCoinsTap,
        ),
      );
    }

    final List<Widget> row2Items = [];
    if (AppConfigService.instance.isFeatureEnabled('badges')) {
      row2Items.add(
        _buildStatItem(
          AppConfigService.instance.translate('badges', 'My Badges'),
          NumberFormat.compact().format(badges),
          onBadgesTap,
        ),
      );
    }
    if (AppConfigService.instance.isFeatureEnabled('p2p_meetings')) {
      row2Items.add(
        _buildStatItem(
          AppConfigService.instance.translate('p2p_meetings', 'P2P Meetings'),
          NumberFormat.compact().format(p2pMeetings),
          onP2pMeetingsTap,
        ),
      );
    }
    if (AppConfigService.instance.isFeatureEnabled('referrals')) {
      row2Items.add(
        _buildStatItem(
          AppConfigService.instance.translate('referrals', 'Referrals'),
          NumberFormat.compact().format(referrals),
          onReferralsTap,
        ),
      );
    }
    if (AppConfigService.instance.isFeatureEnabled('business_deals')) {
      row2Items.add(
        _buildStatItem(
          AppConfigService.instance.translate(
            'business_deals',
            'Business Deals',
          ),
          NumberFormat.compact().format(businessDeals),
          onBusinessDealsTap,
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── Cover + Headcard stack ─────────────────────────────────
        Stack(
          clipBehavior: Clip.none,
          children: [
            // Cover photo
            _buildCoverLayer(),

            // Headcard white card below cover
            Padding(
              padding: EdgeInsets.only(top: _coverBandHeight - scaleFor(20)),
              child: Container(
                margin: EdgeInsets.symmetric(horizontal: horizontalPadding),
                padding: EdgeInsets.fromLTRB(
                  scaleFor(16),
                  scaleFor(10),
                  scaleFor(16),
                  scaleFor(16),
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(scaleFor(16)),
                  border: Border.all(color: AppColor.borderLight),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Action buttons at the top right (next to avatar)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (isOwnProfile) ...[
                          _buildTonalButton(
                            icon: Iconsax.edit,
                            label: 'Edit',
                            onTap: onEditProfile ?? () {},
                          ),
                          SizedBox(width: scaleFor(8)),
                          _buildGhostCircleButton(
                            icon: Icons.ios_share_outlined,
                            onTap: onShareProfile ?? () {},
                          ),
                        ] else
                          SizedBox(
                            height: scaleFor(34),
                          ), // Spacer to maintain size when no buttons
                      ],
                    ),
                    // City below buttons row
                    if (_buildLocationLabel() != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: EdgeInsets.only(top: scaleFor(6)),
                              child: _buildPill(
                                icon: Icons.location_on_outlined,
                                label: _buildLocationLabel()!,
                                iconColor: AppColor.textSecondary,
                                bgColor: AppColor.backgroundSecondary,
                                textColor: AppColor.textSecondary,
                              ),
                            ),
                            if (timezone != null && timezone!.trim().isNotEmpty)
                              Padding(
                                padding: EdgeInsets.only(
                                  top: scaleFor(4),
                                  right: scaleFor(4),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.access_time,
                                      size: scaleFor(11),
                                      color: AppColor.textSecondary,
                                    ),
                                    SizedBox(width: scaleFor(3)),
                                    Flexible(
                                      child: Text(
                                        timezone!.trim(),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: AppColor.textSecondary,
                                          fontSize: scaleFor(11),
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ),
                    SizedBox(height: scaleFor(10)),

                    // ── Identity ──────────────────────────────────
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // 1. Name
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                fullName.toUpperCase(),
                                style: AppTypography.headingMedium.copyWith(
                                  fontSize: scaleFor(18),
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.textHeading,
                                  letterSpacing: 1.1,
                                ),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isVerifiedPeer) ...[
                              SizedBox(width: scaleFor(6)),
                              Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: scaleFor(6),
                                  vertical: scaleFor(2),
                                ),
                                decoration: BoxDecoration(
                                  color: AppColor.infoLight,
                                  borderRadius: BorderRadius.circular(
                                    scaleFor(4),
                                  ),
                                  border: Border.all(
                                    color: AppColor.info.withValues(alpha: 0.3),
                                    width: 0.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.verified,
                                      size: scaleFor(12),
                                      color: AppColor.info,
                                    ),
                                    SizedBox(width: scaleFor(3)),
                                    Text(
                                      'VERIFIED',
                                      style: TextStyle(
                                        color: AppColor.info,
                                        fontSize: scaleFor(8),
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),

                        // 2. Business Name / Designation
                        if (designation != null || companyName != null)
                          Padding(
                            padding: EdgeInsets.only(top: scaleFor(3)),
                            child: Text(
                              _buildDesignationText(),
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.primary,
                                fontWeight: FontWeight.w600,
                                fontSize: scaleFor(13.5),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),

                        // 3. Category
                        if (category != null && category!.trim().isNotEmpty)
                          Padding(
                            padding: EdgeInsets.only(top: scaleFor(3)),
                            child: Row(
                              children: [
                                Icon(
                                  Iconsax.category,
                                  size: scaleFor(12),
                                  color: AppColor.textSecondary,
                                ),
                                SizedBox(width: scaleFor(4)),
                                Flexible(
                                  child: Text(
                                    category!.trim(),
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColor.textSecondary,
                                      fontWeight: FontWeight.w500,
                                      fontSize: scaleFor(12.5),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),

                        // 4. City, Country
                        // if (_buildLocationLabel() != null)
                        //   Padding(
                        //     padding: EdgeInsets.only(top: scaleFor(3)),
                        //     child: Row(
                        //       children: [
                        //         Icon(
                        //           Iconsax.location,
                        //           size: scaleFor(12),
                        //           color: AppColor.textSecondary,
                        //         ),
                        //         SizedBox(width: scaleFor(4)),
                        //         Flexible(
                        //           child: Text(
                        //             _buildLocationLabel()!,
                        //             style: AppTypography.bodySmall.copyWith(
                        //               color: AppColor.textSecondary,
                        //               fontWeight: FontWeight.w500,
                        //               fontSize: scaleFor(12.5),
                        //             ),
                        //             maxLines: 1,
                        //             overflow: TextOverflow.ellipsis,
                        //           ),
                        //         ),
                        //       ],
                        //     ),
                        //   ),
                      ],
                    ),

                    // ── Stats rows (Dynamically guarded & translated) ──
                    if (row1Items.isNotEmpty || row2Items.isNotEmpty) ...[
                      SizedBox(height: scaleFor(16)),
                      Divider(height: 1, color: AppColor.dividerLight),
                      SizedBox(height: scaleFor(12)),
                    ],
                    if (row1Items.isNotEmpty) ...[
                      Row(
                        children: [
                          for (int i = 0; i < row1Items.length; i++) ...[
                            if (i > 0) _buildStatDivider(),
                            Expanded(child: row1Items[i]),
                          ],
                        ],
                      ),
                    ],
                    if (row1Items.isNotEmpty && row2Items.isNotEmpty) ...[
                      SizedBox(height: scaleFor(12)),
                      Divider(height: 1, color: AppColor.dividerLight),
                      SizedBox(height: scaleFor(12)),
                    ],
                    if (row2Items.isNotEmpty) ...[
                      Row(
                        children: [
                          for (int i = 0; i < row2Items.length; i++) ...[
                            if (i > 0) _buildStatDivider(),
                            Expanded(child: row2Items[i]),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // ── Avatar — overlaps cover and headcard ────────────
            Positioned(
              top: _coverBandHeight - avatarSize / 2.0 - scaleFor(12),
              left: horizontalPadding + scaleFor(24),
              child: GestureDetector(
                onTap: onAvatarTap,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: UserStatusAvatar(
                    userId: userId,
                    avatarUrl: avatarUrl,
                    userName: fullName,
                    completionPercentage: completionPercentage,
                    medalRank: medalRank,
                    size: avatarSize,
                    showOnlineStatus: false,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ── Helper Widgets ────────────────────────────────────────────────

  Widget _buildTonalButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(10)),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: scaleFor(12),
            vertical: scaleFor(7),
          ),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(scaleFor(10)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: scaleFor(15), color: AppColor.primary),
              SizedBox(width: scaleFor(5)),
              Text(
                label,
                style: TextStyle(
                  color: AppColor.primary,
                  fontSize: scaleFor(12),
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGhostCircleButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(24)),
        child: Container(
          padding: EdgeInsets.all(scaleFor(8)),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: AppColor.borderLight),
            color: AppColor.backgroundSecondary,
          ),
          child: Icon(icon, size: scaleFor(16), color: AppColor.textSecondary),
        ),
      ),
    );
  }

  Widget _buildPill({
    IconData? icon,
    required String label,
    required Color bgColor,
    required Color textColor,
    Color? iconColor,
  }) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(8),
        vertical: scaleFor(4),
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(scaleFor(20)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: scaleFor(11), color: iconColor ?? textColor),
            SizedBox(width: scaleFor(3)),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: textColor,
                fontSize: scaleFor(11),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            value,
            style: TextStyle(
              color: AppColor.textHeading,
              fontWeight: FontWeight.w600,
              fontSize: scaleFor(16),
            ),
          ),
          SizedBox(height: scaleFor(2)),
          Text(
            label,
            style: TextStyle(
              color: AppColor.textSecondary,
              fontSize: scaleFor(10),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatDivider() {
    return Container(height: scaleFor(28), width: 1, color: AppColor.divider);
  }

  String _buildDesignationText() {
    if (designation != null && companyName != null) {
      return '$designation at $companyName';
    }
    return designation ?? companyName ?? '';
  }

  String? _buildLocationLabel() {
    final parts = [city, state, country]
        .where((s) => s != null && s.trim().isNotEmpty)
        .map((s) => s!.trim())
        .toList();
    if (parts.isNotEmpty) {
      return parts.join(', ');
    }
    if (location != null && location!.isNotEmpty) {
      return location;
    }
    return null;
  }

  Widget _buildCoverLayer() {
    if (coverUrl != null && coverUrl!.isNotEmpty) {
      if (coverUrl!.startsWith('http')) {
        return Stack(
          children: [
            Image.network(
              coverUrl!,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              width: double.infinity,
              height: _coverBandHeight,
              errorBuilder: (_, _, _) => _buildPlaceholder(),
            ),
            _buildCoverGradient(),
          ],
        );
      } else {
        return Stack(
          children: [
            Image.asset(
              coverUrl!,
              fit: BoxFit.cover,
              alignment: Alignment.center,
              width: double.infinity,
              height: _coverBandHeight,
              errorBuilder: (_, _, _) => _buildPlaceholder(),
            ),
            _buildCoverGradient(),
          ],
        );
      }
    }
    return _buildPlaceholder();
  }

  Widget _buildCoverGradient() {
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.transparent, Colors.black.withValues(alpha: 0.15)],
          ),
        ),
      ),
    );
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
            AppColor.primary.withValues(alpha: 0.25),
            AppColor.secondary.withValues(alpha: 0.25),
          ],
        ),
      ),
      child: Center(
        child: Opacity(
          opacity: 0.12,
          child: Image.asset(
            'assets/circlelogo.png',
            width: scaleFor(80),
            errorBuilder: (_, _, _) => const Icon(Icons.image, size: 48),
          ),
        ),
      ),
    );
  }
}
