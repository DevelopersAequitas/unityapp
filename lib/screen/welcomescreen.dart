import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/screen/auth_guard.dart';

/// Decorative dot grid widget matching the mockup styling
class DotGrid extends StatelessWidget {
  final int rows;
  final int columns;
  final Color? color;

  const DotGrid({super.key, this.rows = 4, this.columns = 3, this.color});

  @override
  Widget build(BuildContext context) {
    final dotColor = color ?? AppColor.primary;
    return Opacity(
      opacity: 0.45,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: List.generate(
          rows,
          (r) => Padding(
            padding: const EdgeInsets.only(bottom: 5.0),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(
                columns,
                (c) => Container(
                  width: 4.5,
                  height: 4.5,
                  margin: const EdgeInsets.only(right: 5.0),
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pastel background painter giving a smooth, clean pastel backdrop
class WelcomeBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // 1. Soft pastel background gradient spanning the top 50%
    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        const Color(0xFFEBF3FF), // Very soft pastel blue
        const Color(0xFFF4F8FE),
        Colors.white,
      ],
      stops: const [0.0, 0.5, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);

    // 2. Soft pastel organic ambient blur circle top-left
    final circlePaint1 = Paint()
      ..color = const Color(0xFFD0E3FF).withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 50);
    canvas.drawCircle(
      Offset(size.width * 0.1, size.height * 0.1),
      120,
      circlePaint1,
    );

    // 3. Soft pastel organic ambient blur circle top-right
    final circlePaint2 = Paint()
      ..color = const Color(0xFFE2ECFD).withValues(alpha: 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 60);
    canvas.drawCircle(
      Offset(size.width * 0.9, size.height * 0.25),
      140,
      circlePaint2,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// WelcomeScreen - Guest screen designed matching the mockups
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Could not launch $url');
    }
  }

  Widget _buildLoginButton(BuildContext context) {
    return PrimaryPillButton(
      label: 'Login',
      height: 54,
      borderRadius: 16,
      backgroundColor: AppColor.buttonbackgroundcolor,
      onPressed: () {
        Navigator.push<void>(
          context,
          MaterialPageRoute<void>(builder: (context) => const LoginScreen()),
        );
      },
    );
  }

  Widget _buildJoinButton(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColor.buttonbackgroundcolor, width: 1.5),
      ),
      child: PrimaryPillButton(
        label: AppConfigService.instance.translate('join_now', 'Join Now'),
        height: 54,
        borderRadius: 16,
        hasElevation: false,
        backgroundColor: Colors.transparent,
        textStyle: TextStyle(
          color: AppColor.buttonbackgroundcolor,
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
        onPressed: () {
          Navigator.push<void>(
            context,
            MaterialPageRoute<void>(
              builder: (context) => const RegisterScreen(),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = AppConfigService.instance.translate(
      'welcome_title',
      "Welcome to Peers Global",
    );
    const welcomePrefix = "Welcome to";
    final hasWelcomePrefix = titleText.toLowerCase().startsWith(
      welcomePrefix.toLowerCase(),
    );
    final restOfTitle = hasWelcomePrefix
        ? titleText.substring(welcomePrefix.length).trim()
        : titleText;

    // Responsive Top Wave Height for background elements spacing
    final screenHeight = MediaQuery.of(context).size.height;

    return GuestGuard(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              // 1. Background custom wave painter
              Positioned.fill(
                child: CustomPaint(painter: WelcomeBackgroundPainter()),
              ),

              // 2. World Map SVG Overlay (Height increased, ShaderMask bottom-to-top light->dark gradient opacity)
              Positioned(
                top: screenHeight * 0.06,
                left: 16,
                right: 16,
                child: Opacity(
                  opacity: 0.42,
                  child: SvgPicture.asset(
                    'assets/world_map.svg',
                    height: 180,
                    fit: BoxFit.contain,
                    colorFilter: ColorFilter.mode(
                      AppColor.primary.withValues(alpha: 0.45),
                      BlendMode.srcIn,
                    ),
                  ),
                ),
              ),

              // 3. Dot Grid (Top Right)
              // Positioned(
              //   top: 50,
              //   right: 24,
              //   child: DotGrid(
              //     rows: 4,
              //     columns: 3,
              //     color: AppColor.primary.withValues(alpha: 0.35),
              //   ),
              // ),

              // 4. Foreground Content Column
              Positioned.fill(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          children: [
                            SizedBox(height: screenHeight * 0.35),

                            // App Icon Badge (Top section, smaller)
                            Container(
                              padding: const EdgeInsets.all(0),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(16),
                                // boxShadow: [
                                //   BoxShadow(
                                //     color: AppColor.primary.withValues(
                                //       alpha: 0.15,
                                //     ),
                                //     blurRadius: 18,
                                //     offset: const Offset(0, 6),
                                //   ),
                                // ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(22),
                                child: Image.asset(
                                  'assets/icon-bg.png',
                                  height: 120,
                                  width: 120,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      Image.asset(
                                        'assets/icon.png',
                                        height: 52,
                                        width: 52,
                                        fit: BoxFit.contain,
                                      ),
                                ),
                              ),
                            ),
                            SizedBox(height: screenHeight * 0.05),

                            // Welcoming Title Headers
                            if (hasWelcomePrefix) ...[
                              Text(
                                welcomePrefix,
                                textAlign: TextAlign.center,
                                style: AppTypography.h3.copyWith(
                                  color: AppColor.textSecondary,
                                  fontWeight: FontWeight.w500,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                restOfTitle.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: AppTypography.h1.bold.copyWith(
                                  color: AppColor.primary,
                                  fontSize: 26,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ] else ...[
                              Text(
                                titleText.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: AppTypography.h1.bold.copyWith(
                                  color: AppColor.primary,
                                  fontSize: 28,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ],
                            const SizedBox(height: 12),

                            // Subtitle
                            SizedBox(
                              width: 280,
                              child: Text(
                                AppConfigService.instance.translate(
                                  'welcome_subtitle',
                                  "World's First Community of Collaboration",
                                ),
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColor.textSecondary,
                                  height: 1.45,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(height: 48),

                            // Decorative Dot Line
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 48,
                                  height: 1.2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        AppColor.primary.withValues(
                                          alpha: 0.35,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 6,
                                  height: 6,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColor.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Container(
                                  width: 48,
                                  height: 1.2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColor.primary.withValues(
                                          alpha: 0.35,
                                        ),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Bottom Action Area
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 28),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLoginButton(context),
                          const SizedBox(height: 10),
                          _buildJoinButton(context),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                color: AppColor.primary,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: AppTypography.captionSmall.copyWith(
                                      color: AppColor.textSecondary,
                                      fontSize: 11,
                                      height: 1.4,
                                    ),
                                    children: [
                                      const TextSpan(
                                        text:
                                            'By continuing, you agree to our ',
                                      ),
                                      TextSpan(
                                        text: 'Terms of Service',
                                        style: TextStyle(
                                          color: AppColor.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => _launchUrl(
                                            'https://peersglobal.com/terms-conditions/',
                                          ),
                                      ),
                                      const TextSpan(text: ' and '),
                                      TextSpan(
                                        text: 'Privacy Policy',
                                        style: TextStyle(
                                          color: AppColor.primary,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        recognizer: TapGestureRecognizer()
                                          ..onTap = () => _launchUrl(
                                            'https://peersglobal.com/privacy-policy/',
                                          ),
                                      ),
                                      const TextSpan(text: '.'),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
