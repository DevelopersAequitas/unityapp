import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:unity/widgets/animated_rank_avatar.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfileShareCard extends StatelessWidget {
  final ProfileEntity profile;

  const ProfileShareCard({super.key, required this.profile});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 340,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey.shade50, // Plain white background as requested, slightly off-white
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Section
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // Cover photo (no filled backing box — blends with card when letterboxed)
              Container(
                margin: const EdgeInsets.only(bottom: 38), // Space for half avatar
                height: 140,
                width: double.infinity,
                child: profile.coverPhotoId != null && profile.coverPhotoId!.startsWith('http')
                    ? Align(
                        alignment: Alignment.topCenter,
                        child: Image.network(
                          profile.coverPhotoId!,
                          width: double.infinity,
                          fit: BoxFit.contain,
                          filterQuality: FilterQuality.high,
                        ),
                      )
                    : profile.coverPhotoId != null && profile.coverPhotoId!.startsWith('assets/')
                        ? Align(
                            alignment: Alignment.topCenter,
                            child: Image.asset(
                              profile.coverPhotoId!,
                              width: double.infinity,
                              fit: BoxFit.contain,
                              filterQuality: FilterQuality.high,
                            ),
                          )
                        : const Center(
                            child: Icon(
                              Icons.image_outlined,
                              color: Colors.grey,
                              size: 48,
                            ),
                          ),
              ),
              // Avatar
              Positioned(
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: AnimatedRankAvatar(
                    avatarUrl: profile.avatar,
                    userName: profile.fullName,
                    completionPercentage: profile.completionPercentage,
                    medalRank: profile.medalRank,
                    size: 76,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Name & Badges
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                profile.fullName,
                style: AppTypography.h1.copyWith(
                  color: Colors.black,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              if (profile.designation != null || profile.companyName != null)
                Text(
                  _buildDesignationText(),
                  style: AppTypography.body.copyWith(
                    color: AppColor.buttonbackgroundcolor,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
              if ((profile.about != null && profile.about!.isNotEmpty) || profile.bio.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  (profile.about?.isNotEmpty == true) ? profile.about! : profile.bio,
                  style: AppTypography.bodyMedium.copyWith(
                    color: Colors.black87,
                    height: 1.4,
                    fontSize: 12,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // Basic Info Section
          if (_hasBasicInfo()) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'BASIC INFO',
                    style: AppTypography.caption.copyWith(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (profile.location != null && profile.location!.isNotEmpty)
                    _buildInfoListRow(Icons.location_on, profile.location!),
                  if (profile.gender != null && profile.gender!.isNotEmpty)
                    _buildInfoListRow(Icons.person, profile.gender!),
                  if (profile.dob != null)
                    _buildInfoListRow(Icons.cake, _formatDate(profile.dob!)),
                  if (profile.experienceYears != null)
                    _buildInfoListRow(Icons.work, '${profile.experienceYears}Y+ Exp'),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Experience Summary
          if (profile.experienceSummary != null && profile.experienceSummary!.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'EXPERIENCE SUMMARY',
                    style: AppTypography.caption.copyWith(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.experienceSummary!,
                    style: AppTypography.bodyMedium.copyWith(
                      color: Colors.black87,
                      height: 1.4,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Circles Joined
          if (profile.joinedCircles.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CIRCLES JOINED',
                    style: AppTypography.caption.copyWith(
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...profile.joinedCircles.map((circle) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        const Icon(Icons.group_work_outlined, size: 14, color: Color(0xFF0A3D56)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            circle.name,
                            style: AppTypography.bodySmall.copyWith(
                              color: Colors.black87,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Joined: ${circle.joinedAt.day}/${circle.joinedAt.month}/${circle.joinedAt.year}',
                              style: AppTypography.caption.copyWith(
                                color: Colors.grey,
                                fontSize: 8,
                              ),
                            ),
                            if (circle.endsAt != null)
                              Text(
                                'Ends: ${circle.endsAt!.day}/${circle.endsAt!.month}/${circle.endsAt!.year}',
                                style: AppTypography.caption.copyWith(
                                  color: Colors.orange.shade700.withOpacity(0.8),
                                  fontSize: 8,
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  )),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Skills & Interests
          if (profile.skills.isNotEmpty || profile.interests.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.grey.shade200),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (profile.skills.isNotEmpty) ...[
                    Text(
                      'SKILLS',
                      style: AppTypography.caption.copyWith(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: profile.skills.asMap().entries.map((e) => _buildChip(e.value, e.key)).toList(),
                    ),
                    if (profile.interests.isNotEmpty) const SizedBox(height: 20),
                  ],
                  if (profile.interests.isNotEmpty) ...[
                    Text(
                      'INTERESTS',
                      style: AppTypography.caption.copyWith(
                        color: Colors.grey.shade600,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: profile.interests.asMap().entries.map((e) => _buildChip(e.value, e.key + 2)).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Connect & QR Code
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (profile.socialLinks != null || (profile.website != null && profile.website!.isNotEmpty)) ...[
                        Text(
                          'CONNECT',
                          style: AppTypography.caption.copyWith(
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 1.2,
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (profile.socialLinks?.linkedin != null && profile.socialLinks!.linkedin!.isNotEmpty)
                          _buildSocialLinkRow(
                            context,
                            asset: 'assets/linkdin.png',
                            displayText: _formatUrl(profile.socialLinks!.linkedin!),
                            url: profile.socialLinks!.linkedin!,
                          ),
                        if (profile.socialLinks?.facebook != null && profile.socialLinks!.facebook!.isNotEmpty)
                          _buildSocialLinkRow(
                            context,
                            asset: 'assets/facebook.png',
                            displayText: _formatUrl(profile.socialLinks!.facebook!),
                            url: profile.socialLinks!.facebook!,
                          ),
                        if (profile.socialLinks?.instagram != null && profile.socialLinks!.instagram!.isNotEmpty)
                          _buildSocialLinkRow(
                            context,
                            asset: 'assets/instagram.png',
                            displayText: _formatUrl(profile.socialLinks!.instagram!),
                            url: profile.socialLinks!.instagram!,
                          ),
                        if (profile.website != null && profile.website!.isNotEmpty)
                          _buildSocialLinkRowWebsite(
                            context,
                            displayText: _formatUrl(profile.website!),
                            url: profile.website!,
                          )
                        else if (profile.socialLinks?.website != null && profile.socialLinks!.website!.isNotEmpty)
                          _buildSocialLinkRowWebsite(
                            context,
                            displayText: _formatUrl(profile.socialLinks!.website!),
                            url: profile.socialLinks!.website!,
                          ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                // QR Code
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey[100]!),
                  ),
                  child: QrImageView(
                    data: 'https://peersunity.com/?profile=${profile.id}',
                    version: QrVersions.auto,
                    size: 60.0,
                    gapless: false,
                    errorCorrectionLevel: QrErrorCorrectLevel.M,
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
              ],
            ),
          ),

          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 20),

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
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Connect · Collaborate · Empower',
                    style: AppTypography.caption.copyWith(
                      color: Colors.grey,
                      fontSize: 9,
                    ),
                  ),
                ],
              ),
              Image.asset('assets/Peers Global Unity Logo.png', height: 36),
            ],
          ),
        ],
      ),
    );
  }

  bool _hasBasicInfo() {
    return (profile.location?.isNotEmpty ?? false) ||
           (profile.gender?.isNotEmpty ?? false) ||
           (profile.dob != null) ||
           (profile.experienceYears != null);
  }

  Widget _buildInfoListRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF0A3D56)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: AppTypography.body.copyWith(
                color: Colors.black87,
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  static const List<Color> _pastelBgs = [
    Color(0xFFE8F5E9),
    Color(0xFFE3F2FD),
    Color(0xFFF3E5F5),
    Color(0xFFFFF3E0),
    Color(0xFFFFEBEE),
  ];

  static const List<Color> _pastelTexts = [
    Color(0xFF2E7D32),
    Color(0xFF1565C0),
    Color(0xFF6A1B9A),
    Color(0xFFEF6C00),
    Color(0xFFC62828),
  ];

  Widget _buildChip(String text, int index) {
    final bgColor = _pastelBgs[index % _pastelBgs.length];
    final textColor = _pastelTexts[index % _pastelTexts.length];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: AppTypography.caption.copyWith(
          color: textColor,
          fontWeight: FontWeight.bold,
          fontSize: 11,
        ),
      ),
    );
  }

  String _formatUrl(String url) {
    String formatted = url
        .replaceAll('https://', '')
        .replaceAll('http://', '')
        .replaceAll('www.', '');
    if (formatted.endsWith('/')) {
      formatted = formatted.substring(0, formatted.length - 1);
    }
    return formatted;
  }

  Widget _buildSocialLinkRow(
    BuildContext context, {
    required String asset,
    required String displayText,
    required String url,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _openUrl(context, url),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(asset, width: 14, height: 14),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    displayText,
                    style: AppTypography.caption.copyWith(
                      color: Colors.blueGrey[700],
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSocialLinkRowWebsite(
    BuildContext context, {
    required String displayText,
    required String url,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _openUrl(context, url),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.language, size: 14, color: Colors.blueGrey),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    displayText,
                    style: AppTypography.caption.copyWith(
                      color: Colors.blueGrey[700],
                      fontSize: 11,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openUrl(BuildContext context, String rawUrl) async {
    final uri = _normalizeUrl(rawUrl);
    if (uri == null) return;

    try {
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open link.')),
        );
      }
    }
  }

  Uri? _normalizeUrl(String rawUrl) {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return null;
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.tryParse(trimmed);
    }
    if (trimmed.startsWith('www.')) {
      return Uri.tryParse('https://$trimmed');
    }
    return Uri.tryParse('https://$trimmed');
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && com != null) return '$des at $com';
    return des ?? com ?? '';
  }
}
