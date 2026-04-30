import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:qr_flutter/qr_flutter.dart';

class ProfileShareCard extends StatelessWidget {
  final ProfileEntity profile;

  const ProfileShareCard({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 450,
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white, // Plain white background as requested
        borderRadius: BorderRadius.circular(40),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 40,
            offset: const Offset(0, 20),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Section
          Stack(
            clipBehavior: Clip.none,
            children: [
              // Cover Photo
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  height: 160,
                  width: double.infinity,
                  color: Colors.grey[200],
                  child: profile.coverPhotoId != null &&
                          profile.coverPhotoId!.startsWith('http')
                      ? Image.network(profile.coverPhotoId!, fit: BoxFit.cover)
                      : profile.coverPhotoId != null &&
                              profile.coverPhotoId!.startsWith('assets/')
                          ? Image.asset(profile.coverPhotoId!, fit: BoxFit.cover)
                          : const Center(
                              child: Icon(
                                Icons.image_outlined,
                                color: Colors.grey,
                                size: 48,
                              ),
                            ),
                ),
              ),
              
              // Avatar
              Positioned(
                bottom: -50,
                left: 24,
                child: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: CircleAvatar(
                    radius: 55,
                    backgroundColor: Colors.grey[200],
                    backgroundImage: profile.avatar.startsWith('http')
                        ? NetworkImage(profile.avatar)
                        : profile.avatar.startsWith('assets/')
                            ? AssetImage(profile.avatar)
                            : const AssetImage('assets/peersuser.png')
                                as ImageProvider,
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 64),

          // Name & City
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      profile.fullName,
                      style: AppTypography.h1.copyWith(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        fontSize: 32,
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (profile.designation != null || profile.companyName != null)
                      Text(
                        _buildDesignationText(),
                        style: AppTypography.body.copyWith(
                          color: AppColor.buttonbackgroundcolor,
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                  ],
                ),
              ),
              // City Name
              if (profile.location != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[200]!),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.location_on, size: 16, color: Colors.grey),
                      const SizedBox(width: 6),
                      Text(
                        profile.location!,
                        style: AppTypography.caption.copyWith(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 24),

          // About Section
          if (profile.experienceSummary != null && profile.experienceSummary!.isNotEmpty) ...[
            Text(
              'ABOUT',
              style: AppTypography.caption.copyWith(
                color: Colors.grey,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              profile.experienceSummary!,
              style: AppTypography.bodyMedium.copyWith(
                color: Colors.black87,
                height: 1.5,
              ),
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 24),
          ],

          // Skills & Interests
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (profile.skills.isNotEmpty)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('SKILLS'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: profile.skills.take(4).map((s) => _buildChip(s, isPrimary: true)).toList(),
                      ),
                    ],
                  ),
                ),
              const SizedBox(width: 24),
              if (profile.interests.isNotEmpty)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSectionTitle('INTERESTS'),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: profile.interests.take(4).map((i) => _buildChip(i)).toList(),
                      ),
                    ],
                  ),
                ),
            ],
          ),

          const SizedBox(height: 32),

          // Social Icons
          Row(
            children: [
              if (profile.socialLinks != null) ...[
                if (profile.socialLinks?.linkedin != null) _buildSocialIcon('assets/linkdin.png'),
                if (profile.socialLinks?.facebook != null) _buildSocialIcon('assets/facebook.png'),
                if (profile.socialLinks?.instagram != null) _buildSocialIcon('assets/instagram.png'),
              ],
              const Spacer(),
              // QR Code and Experience
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[100]!),
                    ),
                    child: QrImageView(
                      data: 'https://peersunity.com/profile?=${profile.id}',
                      version: QrVersions.auto,
                      size: 80.0,
                      gapless: false,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: Colors.black,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (profile.experienceYears != null)
                    Text(
                      '${profile.experienceYears}Y+ Experience',
                      style: AppTypography.bodySmall.copyWith(
                        color: Colors.grey,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 32),
          const Divider(height: 1),
          const SizedBox(height: 24),

          // Footer
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Peers Global Unity',
                    style: AppTypography.h3.copyWith(
                      color: AppColor.buttonbackgroundcolor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Connect · Collaborate · Empower',
                    style: AppTypography.caption.copyWith(color: Colors.grey),
                  ),
                ],
              ),
              Image.asset(
                'assets/Peers Global Unity Logo.png',
                height: 70,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: AppTypography.caption.copyWith(
        color: Colors.grey,
        fontWeight: FontWeight.w800,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildChip(String text, {bool isPrimary = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: isPrimary 
            ? AppColor.buttonbackgroundcolor.withOpacity(0.05)
            : Colors.grey[50],
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isPrimary 
              ? AppColor.buttonbackgroundcolor.withOpacity(0.1)
              : Colors.grey[200]!,
        ),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: isPrimary ? AppColor.buttonbackgroundcolor : Colors.black87,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSocialIcon(String asset) {
    return Container(
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Image.asset(asset, width: 20, height: 20),
    );
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && com != null) return '$des at $com';
    return des ?? com ?? '';
  }
}
