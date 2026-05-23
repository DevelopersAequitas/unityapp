import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:iconsax/iconsax.dart';

class ProfileShareCard extends StatelessWidget {
  final ProfileEntity profile;
  final int? connectionsOverride;
  final bool isSimplified;

  const ProfileShareCard({
    super.key,
    required this.profile,
    this.connectionsOverride,
    this.isSimplified = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 380,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1), width: 1),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header Section: Cover + Avatar + Info
            _buildHeader(),

            // Content Section
            Padding(
              padding: EdgeInsets.fromLTRB(24, isSimplified ? 110 : 85, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Basic Info Section
                  _buildBasicInfoSection(),

                  if (!isSimplified)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Divider(
                        height: 1,
                        thickness: 1,
                        color: Color(0xFFF0F0F0),
                      ),
                    ),

                  // Skills & Interests
                  if (profile.skills.isNotEmpty ||
                      profile.interests.isNotEmpty) ...[
                    _buildExpertiseSection(),
                    if (!isSimplified)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.0),
                        child: Divider(
                          height: 1,
                          thickness: 1,
                          color: Color(0xFFF0F0F0),
                        ),
                      ),
                  ],

                  // Goals & Achievements
                  if (profile.goals.isNotEmpty ||
                      profile.achievements.isNotEmpty) ...[
                    _buildVisionSection(),
                    const SizedBox(height: 32),
                  ],

                  // Space before footer
                  SizedBox(height: isSimplified ? 40 : 0),

                  // Footer: QR & Branding
                  _buildFooter(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Cover Image
        Container(
          height: 100,
          width: double.infinity,
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.05),
          ),
          child: profile.coverPhotoId != null
              ? profile.coverPhotoId!.startsWith('http')
                    ? Image.network(
                        profile.coverPhotoId!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildCoverPlaceholder(),
                      )
                    : Image.asset(
                        profile.coverPhotoId!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => _buildCoverPlaceholder(),
                      )
              : _buildCoverPlaceholder(),
        ),

        // Avatar + User Details
        Positioned(
          bottom: isSimplified ? -100 : -55,
          left: 24,
          right: 24,
          child: isSimplified
              ? Column(
                  children: [
                    _buildAvatar(),
                    const SizedBox(height: 12),
                    _buildNameAndDesignation(),
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildAvatar(),
                    const SizedBox(width: 16),
                    Expanded(child: _buildNameAndDesignation()),
                  ],
                ),
        ),
      ],
    );
  }

  Widget _buildAvatar() {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: AnimatedRankAvatar(
        avatarUrl: profile.avatar,
        userName: profile.fullName,
        completionPercentage: profile.completionPercentage,
        medalRank: profile.medalRank,
        size: isSimplified ? 90 : 85,
      ),
    );
  }

  Widget _buildNameAndDesignation() {
    return Column(
      crossAxisAlignment: isSimplified
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!isSimplified) const SizedBox(height: 35),
        Text(
          profile.fullName.toUpperCase(),
          style: AppTypography.h3.copyWith(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w900,
            fontSize: isSimplified ? 20 : 18,
            letterSpacing: 0.5,
          ),
          maxLines: 1,
          textAlign: isSimplified ? TextAlign.center : TextAlign.start,
          overflow: TextOverflow.ellipsis,
        ),
        if (profile.designation != null || profile.companyName != null)
          Padding(
            padding: const EdgeInsets.only(top: 4.0),
            child: Text(
              _buildDesignationText(),
              style: AppTypography.bodySmall.copyWith(
                color: AppColor.primary,
                fontWeight: FontWeight.w700,
                fontSize: isSimplified ? 12 : 11,
              ),
              maxLines: 2,
              textAlign: isSimplified ? TextAlign.center : TextAlign.start,
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
    );
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && com != null) return '$des at $com';
    return des ?? com ?? '';
  }

  Widget _buildCoverPlaceholder() {
    return Center(
      child: Icon(
        Iconsax.image,
        color: AppColor.primary.withValues(alpha: 0.2),
        size: 48,
      ),
    );
  }

  Widget _buildBasicInfoSection() {
    final hasInfo =
        (profile.gender != null && profile.gender!.isNotEmpty) ||
        (profile.location != null && profile.location!.isNotEmpty) ||
        profile.experienceYears != null ||
        profile.dob != null;

    if (!hasInfo) return const SizedBox.shrink();

    if (isSimplified) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (profile.location != null && profile.location!.isNotEmpty) ...[
            _buildInfoItem(Iconsax.location, 'Location', profile.location!),
            const SizedBox(height: 12),
          ],
          if (profile.experienceYears != null) ...[
            _buildInfoItem(
              Iconsax.briefcase,
              'Experience',
              '${profile.experienceYears} Years',
            ),
            const SizedBox(height: 12),
          ],
          if (profile.dob != null) ...[
            _buildInfoItem(
              Iconsax.cake,
              'Birth Date',
              _formatDate(profile.dob!),
            ),
            const SizedBox(height: 12),
          ],
          const SizedBox(height: 8),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('BASIC INFORMATION', Iconsax.user),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColor.background.withValues(alpha: 0.5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.05)),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: profile.gender != null && profile.gender!.isNotEmpty
                        ? _buildInfoItem(
                            Iconsax.user,
                            'Gender',
                            profile.gender!,
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child:
                        profile.location != null && profile.location!.isNotEmpty
                        ? _buildInfoItem(
                            Iconsax.location,
                            'Location',
                            profile.location!,
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: profile.experienceYears != null
                        ? _buildInfoItem(
                            Iconsax.briefcase,
                            'Experience',
                            '${profile.experienceYears} Years',
                          )
                        : const SizedBox.shrink(),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: profile.dob != null
                        ? _buildInfoItem(
                            Iconsax.cake,
                            'Birth Date',
                            _formatDate(profile.dob!),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExpertiseSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isSimplified) ...[
          _buildSectionHeader('EXPERTISE & INTERESTS', Iconsax.medal_star),
          const SizedBox(height: 16),
        ],
        if (profile.skills.isNotEmpty) ...[
          Text(
            'SKILLS',
            style: AppTypography.caption.copyWith(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            children: profile.skills
                .map((s) => _buildChip(s, Colors.black))
                .toList(),
          ),
        ],
        if (profile.interests.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'INTERESTS',
            style: AppTypography.caption.copyWith(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.start,
            children: profile.interests
                .map((i) => _buildChip(i, Colors.black))
                .toList(),
          ),
        ],
      ],
    );
  }

  Widget _buildVisionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isSimplified) ...[
          _buildSectionHeader('VISION & MILESTONES', Iconsax.status_up),
          const SizedBox(height: 16),
        ],
        if (profile.goals.isNotEmpty) ...[
          _buildPointList('GOALS', profile.goals, Iconsax.flag),
          const SizedBox(height: 16),
        ],
        if (profile.achievements.isNotEmpty)
          _buildPointList('ACHIEVEMENTS', profile.achievements, Iconsax.award),
      ],
    );
  }

  Widget _buildFooter() {
    return Row(
      children: [
        // QR Code
        _buildQRCode(size: isSimplified ? 55 : 60),
        const SizedBox(width: 16),
        // Branding
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Peers Global',
                style: AppTypography.h3.copyWith(
                  color: AppColor.primary,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              Text(
                'Community of Collaboration',
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        _buildLogo(),
      ],
    );
  }

  Widget _buildQRCode({required double size}) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: QrImageView(
        data:
            'https://peersunity.com/register?ref=${profile.referralCode ?? profile.id}',
        version: QrVersions.auto,
        size: size,
        gapless: false,
        errorCorrectionLevel: QrErrorCorrectLevel.M,
        eyeStyle: const QrEyeStyle(
          eyeShape: QrEyeShape.square,
          color: AppColor.primary,
        ),
        dataModuleStyle: const QrDataModuleStyle(
          dataModuleShape: QrDataModuleShape.square,
          color: Colors.black,
        ),
      ),
    );
  }

  Widget _buildLogo() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            spreadRadius: 3,
            blurRadius: 6,
            offset: const Offset(0, 0),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: Image.asset(
          'assets/Peers Global Unity Logo.png',
          height: 40,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColor.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 16, color: AppColor.primary),
        ),
        const SizedBox(width: 12),
        Text(
          title,
          style: AppTypography.bodySmall.copyWith(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w900,
            fontSize: 12,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoItem(IconData icon, String label, String value) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColor.primary.withValues(alpha: 0.6)),
        const SizedBox(width: 12),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label.toUpperCase(),
                style: AppTypography.caption.copyWith(
                  color: AppColor.textSecondary.withValues(alpha: 0.5),
                  fontSize: 7,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                value,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w800,
                  fontSize: 10.5,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildChip(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F9FA), // Subtle off-white/grey
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: Colors.black.withValues(alpha: 0.08), // Very subtle border
        ),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: AppColor.textSecondary, // Subtle grey text
          fontWeight: FontWeight.w600, // Medium weight instead of heavy
          fontSize: 10,
        ),
      ),
    );
  }

  Widget _buildPointList(String title, List<String> items, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!isSimplified) ...[
          Text(
            title,
            style: AppTypography.caption.copyWith(
              color: AppColor.textSecondary,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
            ),
          ),
          const SizedBox(height: 8),
        ],
        ...items
            .take(3)
            .map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 12, color: AppColor.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColor.textHeading,
                          fontSize: 11,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
