import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:unity/features/profile/presentation/widgets/twitter_x_button.dart';

class ProfileSocialLinksSection extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileSocialLinksSection({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> activeLinks = [];

    void addLinkIfValid({
      required String platform,
      required String? value,
      required Widget iconWidget,
      required String defaultUrlPrefix,
    }) {
      if (value != null && value.trim().isNotEmpty) {
        String url = value.trim();
        if (!url.startsWith('http://') && !url.startsWith('https://')) {
          if (url.contains('.') && !url.startsWith('@')) {
            url = 'https://$url';
          } else {
            final cleanHandle =
                url.startsWith('@') ? url.substring(1) : url;
            url = '$defaultUrlPrefix$cleanHandle';
          }
        }
        activeLinks.add({
          'platform': platform,
          'url': url,
          'icon': iconWidget,
        });
      }
    }

    // 1. LinkedIn
    addLinkIfValid(
      platform: 'LinkedIn',
      value: profile.socialLinks?.linkedin ?? profile.linkedinProfile,
      iconWidget: FaIcon(
        FontAwesomeIcons.linkedin,
        color: const Color(0xFF0A66C2),
        size: scaleFor(22),
      ),
      defaultUrlPrefix: 'https://linkedin.com/in/',
    );

    // 2. Instagram
    addLinkIfValid(
      platform: 'Instagram',
      value: profile.socialLinks?.instagram ?? profile.instagramHandle,
      iconWidget: FaIcon(
        FontAwesomeIcons.instagram,
        color: const Color(0xFFE1306C),
        size: scaleFor(22),
      ),
      defaultUrlPrefix: 'https://instagram.com/',
    );

    // 3. Facebook
    addLinkIfValid(
      platform: 'Facebook',
      value: profile.socialLinks?.facebook ?? profile.facebookProfile,
      iconWidget: FaIcon(
        FontAwesomeIcons.facebook,
        color: const Color(0xFF1877F2),
        size: scaleFor(22),
      ),
      defaultUrlPrefix: 'https://facebook.com/',
    );

    // 4. Twitter / X
    addLinkIfValid(
      platform: 'Twitter / X',
      value: profile.twitterHandle,
      iconWidget: const SizedBox.shrink(),
      defaultUrlPrefix: 'https://x.com/',
    );

    // 5. YouTube
    addLinkIfValid(
      platform: 'YouTube',
      value: profile.youtubeChannel,
      iconWidget: FaIcon(
        FontAwesomeIcons.youtube,
        color: const Color(0xFFFF0000),
        size: scaleFor(22),
      ),
      defaultUrlPrefix: 'https://youtube.com/@',
    );

    // 6. Website
    addLinkIfValid(
      platform: 'Website',
      value:
          profile.socialLinks?.website ??
          profile.businessWebsite ??
          profile.otherWebsite,
      iconWidget: Icon(
        Icons.language,
        color: AppColor.primary,
        size: scaleFor(24),
      ),
      defaultUrlPrefix: 'https://',
    );

    if (activeLinks.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header
        Text(
          'Social Connections'.toUpperCase(),
          style: AppTypography.caption.copyWith(
            color: AppColor.textTertiary,
            letterSpacing: 1.2,
            fontWeight: FontWeight.w700,
          ),
        ),
        SizedBox(height: scaleFor(10)),
        // Card with icons
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(scaleFor(16)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(14)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Wrap(
            spacing: scaleFor(12),
            runSpacing: scaleFor(12),
            children: activeLinks.map((link) {
              if (link['platform'] == 'Twitter / X') {
                return TwitterXButton(
                  url: link['url']!,
                  scaleFor: scaleFor,
                );
              }
              return Tooltip(
                message: link['platform'] as String,
                child: GestureDetector(
                  onTap: () => _launchUrl(
                    context,
                    link['url']! as String,
                    link['platform']! as String,
                  ),
                  child: Container(
                    width: scaleFor(52),
                    height: scaleFor(52),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundSecondary,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.borderLight),
                    ),
                    alignment: Alignment.center,
                    child: link['icon'] as Widget,
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Future<void> _launchUrl(
    BuildContext context,
    String urlString,
    String label,
  ) async {
    try {
      final url = Uri.parse(urlString);
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw 'Could not launch $urlString';
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not open $label'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}
