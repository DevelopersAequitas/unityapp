import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/scale_utils.dart';
import 'package:url_launcher/url_launcher.dart';

class MemberProfileSocialLinks extends StatelessWidget {
  final ProfileSocialLinks? socialLinks;

  const MemberProfileSocialLinks({
    super.key,
    this.socialLinks,
  });

  @override
  Widget build(BuildContext context) {
    if (socialLinks == null) return const SizedBox.shrink();
    
    double scaleFor(double val) => ScaleUtils.scaleByHeight(context, val);
    final List<Map<String, String>> links = [];

    if (socialLinks!.facebook != null && socialLinks!.facebook!.isNotEmpty) {
      links.add({
        'asset': 'assets/facebook.png',
        'url': socialLinks!.facebook!,
        'label': 'Facebook',
      });
    }
    if (socialLinks!.linkedin != null && socialLinks!.linkedin!.isNotEmpty) {
      links.add({
        'asset': 'assets/linkdin.png',
        'url': socialLinks!.linkedin!,
        'label': 'LinkedIn',
      });
    }
    if (socialLinks!.instagram != null && socialLinks!.instagram!.isNotEmpty) {
      links.add({
        'asset': 'assets/instagram.png',
        'url': socialLinks!.instagram!,
        'label': 'Instagram',
      });
    }

    if (links.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Social Media',
          style: AppTypography.titleSmall.bold.withColor(Colors.grey.shade900),
        ),
        SizedBox(height: scaleFor(12)),
        Wrap(
          spacing: scaleFor(16),
          children: links.map((link) => GestureDetector(
            onTap: () => _launchSocialUrl(context, link['url']!, link['label']!),
            child: Image.asset(
              link['asset']!,
              width: scaleFor(36),
              height: scaleFor(36),
              fit: BoxFit.contain,
            ),
          )).toList(),
        ),
        SizedBox(height: scaleFor(20)),
      ],
    );
  }

  Future<void> _launchSocialUrl(BuildContext context, String urlString, String label) async {
    try {
      if (!urlString.startsWith('http')) {
        urlString = 'https://$urlString';
      }
      final url = Uri.parse(urlString);
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open $label')),
        );
      }
    }
  }
}
