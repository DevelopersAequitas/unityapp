import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/theme/color/app_color.dart';

/// A shared widget to display Terms of Service and Privacy Policy links
/// used at the bottom of Login and Registration screens.
class AuthTermsConditionsWidget extends StatelessWidget {
  const AuthTermsConditionsWidget({super.key});

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 24.0),
      child: RichText(
        textAlign: TextAlign.center,
        text: TextSpan(
          style: AppTypography.bodySmall.copyWith(
            color: Colors.grey.shade600,
            height: 1.5,
          ),
          children: [
            const TextSpan(text: 'By continuing, you agree to our '),
            TextSpan(
              text: 'Terms of Service',
              style: AppTypography.bodySmall.bold.copyWith(
                color: AppColor.buttonbackgroundcolor,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () =>
                    _launchUrl('https://peersglobal.com/terms-conditions/'),
            ),
            const TextSpan(text: ' and '),
            TextSpan(
              text: 'Privacy Policy',
              style: AppTypography.bodySmall.bold.copyWith(
                color: AppColor.buttonbackgroundcolor,
              ),
              recognizer: TapGestureRecognizer()
                ..onTap = () =>
                    _launchUrl('https://peersglobal.com/privacy-policy/'),
            ),
            const TextSpan(text: '.'),
          ],
        ),
      ),
    );
  }
}
