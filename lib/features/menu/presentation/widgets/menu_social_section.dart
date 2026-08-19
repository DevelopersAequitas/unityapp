import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:unity/services/app_config_service.dart';

class MenuSocialSection extends StatelessWidget {
  const MenuSocialSection({super.key});

  @override
  Widget build(BuildContext context) {
    final linkedinUrl = AppConfigService.instance.getSocialLink(
      'linkedin',
      'https://www.linkedin.com/company/peersglobal',
    );
    final instagramUrl = AppConfigService.instance.getSocialLink(
      'instagram',
      'https://www.instagram.com/peersglobal/?hl=en',
    );
    final facebookUrl = AppConfigService.instance.getSocialLink(
      'facebook',
      'https://www.facebook.com/PeersGlobalCommunity/',
    );
    final websiteUrl = AppConfigService.instance.getSocialLink(
      'website',
      'https://www.peersglobal.com',
    );
    final websiteDisplay = websiteUrl.replaceFirst('https://', '').replaceFirst('http://', '').replaceFirst('www.', '');

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            AppConfigService.instance.translate('follow_us_on', 'Follow Us On'),
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColor.textSecondary,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _buildSocialIcon(
              FontAwesomeIcons.linkedin,
              'linkedin',
              linkedinUrl,
            ),
            const SizedBox(width: 20),
            _buildSocialIcon(
              FontAwesomeIcons.instagram,
              'instagram',
              instagramUrl,
            ),
            const SizedBox(width: 20),
            _buildSocialIcon(
              FontAwesomeIcons.facebook,
              'facebook',
              facebookUrl,
            ),
          ],
        ),
        const SizedBox(height: 32),
        InkWell(
          onTap: () => _launchUrl(websiteUrl),
          child: Text(
            websiteDisplay.isNotEmpty ? 'www.$websiteDisplay' : 'www.peersglobal.com',
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColor.primary,
            ),
          ),
        ),
        const SizedBox(height: 40),
      ],
    );
  }

  Widget _buildSocialIcon(dynamic icon, String type, String url) {
    Widget iconWidget;
    if (type == 'instagram') {
      iconWidget = ShaderMask(
        shaderCallback: (bounds) => const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [
            Color(0xFF405DE6),
            Color(0xFF5851DB),
            Color(0xFF833AB4),
            Color(0xFFC13584),
            Color(0xFFE1306C),
            Color(0xFFFD1D1D),
            Color(0xFFF56040),
            Color(0xFFFCAF45),
            Color(0xFFFFDC80),
          ],
        ).createShader(bounds),
        child: FaIcon(
          icon,
          color: Colors.white,
          size: 32,
        ),
      );
    } else {
      final Color iconColor = type == 'facebook' ? const Color(0xFF1877F2) : const Color(0xFF0A66C2);
      iconWidget = FaIcon(
        icon,
        color: iconColor,
        size: 32,
      );
    }

    return GestureDetector(
      onTap: () => _launchUrl(url),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: iconWidget,
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
