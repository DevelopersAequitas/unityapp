import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:unity/constants/app_assets.dart';
import 'package:iconsax/iconsax.dart';

class ProfileModernShareCard extends StatelessWidget {
  final ProfileEntity profile;
  final int? connectionsOverride;

  const ProfileModernShareCard({
    super.key,
    required this.profile,
    this.connectionsOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 380,
      decoration: BoxDecoration(
        color: const Color(0xFF0A0F1D), // Dark space blue
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. App Top Bar Feel
            _buildAppBar(),
            SizedBox(),
            // 2. Profile Header (Cover + Avatar + Main Info)
            _buildProfileHeader(),

            // 3. Stats Row (App look)
            _buildStatsRow(),

            // 4. Content Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
              child: Column(
                children: [
                  // About Me
                  if (profile.about != null && profile.about!.isNotEmpty)
                    _buildContentCard(
                      title: 'ABOUT ME',
                      icon: Iconsax.user_edit,
                      child: Text(
                        profile.about!,
                        style: AppTypography.bodySmall.copyWith(
                          color: Colors.white.withValues(alpha: 0.7),
                          height: 1.5,
                          fontSize: 11,
                        ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  const SizedBox(height: 16),

                  // Personal Grid
                  _buildPersonalGrid(),

                  const SizedBox(height: 16),

                  // Expertise
                  if (profile.skills.isNotEmpty || profile.interests.isNotEmpty) _buildExpertiseCard(),
                ],
              ),
            ),

            // 5. App Footer / CTA
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            AppEnvironment.product == Product.fampreneur
                ? 'FEMPRENEUR PROFILE'
                : (AppEnvironment.product == Product.greenpreneur
                    ? 'GREENPRENEUR PROFILE'
                    : 'PEERS GLOBAL PROFILE'),
            style: AppTypography.caption.copyWith(
              color: AppColor.primary,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        // Cover Image with rounded bottom corners
        Container(
          height: 100,
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            image: profile.coverPhotoId != null
                ? DecorationImage(
                    image: profile.coverPhotoId!.startsWith('http')
                        ? NetworkImage(profile.coverPhotoId!)
                        : AssetImage(profile.coverPhotoId!) as ImageProvider,
                    fit: BoxFit.cover,
                  )
                : null,
            color: AppColor.primary.withValues(alpha: 0.1),
          ),
          child: profile.coverPhotoId == null
              ? Center(
                  child: Icon(
                    Iconsax.gallery,
                    color: AppColor.primary,
                    size: 40,
                  ),
                )
              : null,
        ),

        // Info Overlay
        Positioned(
          bottom: -70,
          child: Column(
            children: [
              // Avatar (Simplified - removed heavy border/glow)
              Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: AppColor.primary.withValues(alpha: 0.2),
                      blurRadius: 15,
                    ),
                  ],
                ),
                child: AnimatedRankAvatar(
                  avatarUrl: profile.avatar,
                  userName: profile.fullName,
                  completionPercentage: profile.completionPercentage,
                  medalRank: profile.medalRank,
                  size: 95,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    profile.fullName.toUpperCase(),
                    style: AppTypography.h3.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 20,
                      letterSpacing: 1.5,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(Iconsax.verify, color: AppColor.primary, size: 18),
                ],
              ),
              Text(
                _buildDesignationText(),
                style: AppTypography.bodySmall.copyWith(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    return Padding(
      padding: const EdgeInsets.only(top: 85, bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _buildStatItem('POSTS', _formatNumber(profile.posts)),
          _buildStatDivider(),
          _buildStatItem(
            'CONNECTIONS',
            _formatNumber(connectionsOverride ?? profile.connections),
          ),
          _buildStatDivider(),
          _buildStatItem('BADGES', _formatNumber(profile.badges)),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: AppTypography.h3.copyWith(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColor.primary,
            fontSize: 8,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildStatDivider() {
    return Container(
      height: 20,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      color: Colors.white.withValues(alpha: 0.1),
    );
  }

  Widget _buildPersonalGrid() {
    return _buildContentCard(
      title: 'BASIC INFO',
      icon: Iconsax.personalcard,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildAppInfoItem(
                  Iconsax.user,
                  'Gender',
                  profile.gender ?? 'N/A',
                ),
              ),
              Expanded(
                child: _buildAppInfoItem(
                  Iconsax.location,
                  'Location',
                  profile.location ?? 'Global',
                ),
              ),
            ],
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12.0),
            child: Divider(color: Colors.white10, height: 1),
          ),
          Row(
            children: [
              Expanded(
                child: _buildAppInfoItem(
                  Iconsax.briefcase,
                  'Experience',
                  '${profile.experienceYears ?? 0}Y+',
                ),
              ),
              Expanded(
                child: _buildAppInfoItem(
                  Iconsax.cake,
                  'Birthday',
                  profile.dob != null ? _formatDate(profile.dob!) : 'Hidden',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpertiseCard() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (profile.skills.isNotEmpty)
          _buildExpertiseSubSection(
            title: 'SKILLS',
            icon: Iconsax.code,
            items: profile.skills,
            color: AppColor.primary,
          ),
        if (profile.skills.isNotEmpty && profile.interests.isNotEmpty) const SizedBox(height: 16),
        if (profile.interests.isNotEmpty)
          _buildExpertiseSubSection(
            title: 'INTERESTS',
            icon: Iconsax.heart,
            items: profile.interests,
            color: Colors.blueGrey,
          ),
      ],
    );
  }

  Widget _buildExpertiseSubSection({
    required String title,
    required IconData icon,
    required List<String> items,
    required Color color,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTypography.caption.copyWith(
                  color: color,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2,
                  fontSize: 10,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: items.map((s) => _buildAppChip(s)).toList(),
          ),
        ],
      ),
    );
  }

  String _formatNumber(int number) {
    return number.toString().replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }

  Widget _buildFooter() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Row(
        children: [
          // Dynamic QR Code Container
          Container(
            padding: const EdgeInsets.all(0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: 0.3),
                  blurRadius: 10,
                ),
              ],
            ),
            child: QrImageView(
              data: 'https://${AppEnvironment.appDomain}/register?ref=${profile.referralCode ?? profile.id}',
              version: QrVersions.auto,
              size: 80.0,
              gapless: false,
              eyeStyle: const QrEyeStyle(
                eyeShape: QrEyeShape.square,
                color: Color(0xFF0A0F1D),
              ),
              dataModuleStyle: const QrDataModuleStyle(
                dataModuleShape: QrDataModuleShape.square,
                color: Color(0xFF0A0F1D),
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'JOIN MY NETWORK',
                  style: AppTypography.caption.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                Text(
                  'Let\'s build the future together.',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white70,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          // App Logo
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: AppAssets.getDynamicLogo(
              height: 45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContentCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: AppColor.primary),
              const SizedBox(width: 8),
              Text(
                title,
                style: AppTypography.caption.copyWith(
                  color: Colors.white.withValues(alpha: 0.4),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildAppInfoItem(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.white30),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label.toUpperCase(),
              style: AppTypography.caption.copyWith(
                color: Colors.white24,
                fontSize: 7,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              value,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAppChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: Colors.white.withValues(alpha: 0.6),
          fontWeight: FontWeight.w600,
          fontSize: 10,
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && com != null) return '$des @ $com';
    return des ?? com ?? '';
  }
}
