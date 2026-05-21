import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_animate/flutter_animate.dart';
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

    // Helper to add link if valid
    void addLinkIfValid({
      required String platform,
      required String? value,
      required Widget iconWidget,
      required String defaultUrlPrefix,
      Color? backgroundColor,
      Color? borderColor,
    }) {
      if (value != null && value.trim().isNotEmpty) {
        String url = value.trim();
        // If it's a username/handle, construct full URL
        if (!url.startsWith('http://') && !url.startsWith('https://')) {
          if (url.contains('.') && !url.startsWith('@')) {
            url = 'https://$url';
          } else {
            // Strip leading '@' if present
            final cleanHandle = url.startsWith('@') ? url.substring(1) : url;
            url = '$defaultUrlPrefix$cleanHandle';
          }
        }

        activeLinks.add({
          'platform': platform,
          'url': url,
          'icon': iconWidget,
          'backgroundColor': backgroundColor ?? Colors.white,
          'borderColor': borderColor ?? AppColor.borderLight,
        });
      }
    }

    // 1. LinkedIn
    final linkedinVal =
        profile.socialLinks?.linkedin ?? profile.linkedinProfile;
    addLinkIfValid(
      platform: 'LinkedIn',
      value: linkedinVal,
      iconWidget: FaIcon(
        FontAwesomeIcons.linkedin,
        color: const Color(0xFF0A66C2),
        size: scaleFor(24),
      ),
      defaultUrlPrefix: 'https://linkedin.com/in/',
    );

    // 2. Instagram
    final instagramVal =
        profile.socialLinks?.instagram ?? profile.instagramHandle;
    addLinkIfValid(
      platform: 'Instagram',
      value: instagramVal,
      iconWidget: FaIcon(
        FontAwesomeIcons.instagram,
        color: const Color(0xFFE1306C),
        size: scaleFor(24),
      ),
      defaultUrlPrefix: 'https://instagram.com/',
    );

    // 3. Facebook
    final facebookVal =
        profile.socialLinks?.facebook ?? profile.facebookProfile;
    addLinkIfValid(
      platform: 'Facebook',
      value: facebookVal,
      iconWidget: FaIcon(
        FontAwesomeIcons.facebook,
        color: const Color(0xFF1877F2),
        size: scaleFor(24),
      ),
      defaultUrlPrefix: 'https://facebook.com/',
    );

    // 4. Twitter / X
    final twitterVal = profile.twitterHandle;
    addLinkIfValid(
      platform: 'Twitter / X',
      value: twitterVal,
      iconWidget: const SizedBox.shrink(),
      defaultUrlPrefix: 'https://x.com/',
    );

    // 5. YouTube
    final youtubeVal = profile.youtubeChannel;
    addLinkIfValid(
      platform: 'YouTube',
      value: youtubeVal,
      iconWidget: FaIcon(
        FontAwesomeIcons.youtube,
        color: const Color(0xFFFF0000),
        size: scaleFor(22),
      ),
      defaultUrlPrefix: 'https://youtube.com/@',
    );

    // 6. Website / Other Website
    final websiteVal =
        profile.socialLinks?.website ??
        profile.businessWebsite ??
        profile.otherWebsite;
    addLinkIfValid(
      platform: 'Website',
      value: websiteVal,
      iconWidget: Icon(
        Icons.language,
        color: AppColor.primary,
        size: scaleFor(26),
      ),
      defaultUrlPrefix: 'https://',
    );

    if (activeLinks.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(scaleFor(16)),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.link, size: scaleFor(20), color: AppColor.primary),
              SizedBox(width: scaleFor(10)),
              Text(
                'Social Connections',
                style: TextStyle(
                  fontSize: scaleFor(14),
                  fontWeight: FontWeight.w700,
                  color: AppColor.textHeading,
                ),
              ),
            ],
          ),
          SizedBox(height: scaleFor(16)),
          Wrap(
            spacing: scaleFor(14),
            runSpacing: scaleFor(14),
            children: activeLinks.map((link) {
              if (link['platform'] == 'Twitter / X') {
                return TwitterXButton(url: link['url']!, scaleFor: scaleFor);
              }
              final bg = link['backgroundColor'] as Color;
              final border = link['borderColor'] as Color;
              return Tooltip(
                message: 'Open ${link['platform']}',
                child:
                    GestureDetector(
                          onTap: () => _launchUrl(
                            context,
                            link['url']!,
                            link['platform']!,
                          ),
                          child: Container(
                            width: scaleFor(48),
                            height: scaleFor(48),
                            decoration: BoxDecoration(
                              color: bg,
                              borderRadius: BorderRadius.circular(scaleFor(10)),
                              border: Border.all(color: border),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: link['icon'] as Widget,
                          ),
                        )
                        .animate(
                          onPlay: (controller) =>
                              controller.repeat(reverse: true),
                        )
                        .scale(
                          begin: const Offset(1.0, 1.0),
                          end: const Offset(1.03, 1.03),
                          duration: 2000.ms,
                          curve: Curves.easeInOut,
                        ),
              );
            }).toList(),
          ),
        ],
      ),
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
            content: Text('Could not open $label Profile'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }
}
