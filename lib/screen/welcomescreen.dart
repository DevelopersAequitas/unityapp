import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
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

  const DotGrid({
    super.key,
    this.rows = 4,
    this.columns = 3,
    this.color,
  });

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

/// Custom background painter drawing top waves, floating leaves, dots, and left wavy lines
class WelcomeBackgroundPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint();

    // 1. Draw background top wave (Layer 1 - extends to ~47% of screen height)
    final path1 = Path();
    path1.moveTo(0, 0);
    path1.lineTo(0, size.height * 0.47);
    path1.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.40,
      size.width,
      size.height * 0.47,
    );
    path1.lineTo(size.width, 0);
    path1.close();

    paint.shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        AppColor.primaryUltraLight,
        AppColor.primaryLight.withValues(alpha: 0.25),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.47));
    canvas.drawPath(path1, paint);

    // 2. Draw foreground top wave (Layer 2 - extends to ~43% of screen height)
    final path2 = Path();
    path2.moveTo(0, 0);
    path2.lineTo(0, size.height * 0.43);
    path2.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.36,
      size.width,
      size.height * 0.43,
    );
    path2.lineTo(size.width, 0);
    path2.close();

    paint.shader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        AppColor.primaryUltraLight.withValues(alpha: 0.7),
        AppColor.secondaryLight.withValues(alpha: 0.12),
      ],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.43));
    canvas.drawPath(path2, paint);

    // 3. Draw wavy lines on the left side
    final linePaint = Paint()
      ..color = AppColor.primary.withValues(alpha: 0.12)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 0; i < 3; i++) {
      final linePath = Path();
      final offsetX = i * 15.0;
      linePath.moveTo(-20 + offsetX, 0);
      linePath.cubicTo(
        35 + offsetX,
        size.height * 0.16,
        15 + offsetX,
        size.height * 0.32,
        -30 + offsetX,
        size.height * 0.45,
      );
      canvas.drawPath(linePath, linePaint);
    }

    // 4. Draw floating leaves/petals using brand primary/secondary palette
    _drawLeaf(
      canvas,
      size.width * 0.15,
      size.height * 0.30,
      24,
      0.6,
      AppColor.primary.withValues(alpha: 0.45),
    );
    _drawLeaf(
      canvas,
      size.width * 0.20,
      size.height * 0.12,
      30,
      0.3,
      AppColor.secondary.withValues(alpha: 0.35),
    );
    _drawLeaf(
      canvas,
      size.width * 0.48,
      size.height * 0.22,
      25,
      -0.4,
      AppColor.primary.withValues(alpha: 0.5),
    );
    _drawLeaf(
      canvas,
      size.width * 0.60,
      size.height * 0.32,
      22,
      -0.6,
      AppColor.secondaryLight.withValues(alpha: 0.4),
    );
    _drawLeaf(
      canvas,
      size.width * 0.78,
      size.height * 0.10,
      34,
      0.8,
      AppColor.secondary.withValues(alpha: 0.4),
    );
    _drawLeaf(
      canvas,
      size.width * 0.88,
      size.height * 0.18,
      28,
      -0.2,
      AppColor.primary.withValues(alpha: 0.5),
    );

    // 5. Draw scattered white circular dots
    final dotPaint = Paint()
      ..color = AppColor.primary.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;

    canvas.drawCircle(
      Offset(size.width * 0.12, size.height * 0.07),
      3.0,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.25, size.height * 0.22),
      3.5,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.32, size.height * 0.13),
      4.0,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.53, size.height * 0.06),
      3.0,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.66, size.height * 0.12),
      3.0,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.72, size.height * 0.20),
      4.5,
      dotPaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.85, size.height * 0.09),
      3.0,
      dotPaint,
    );
  }

  void _drawLeaf(
    Canvas canvas,
    double x,
    double y,
    double leafSize,
    double angle,
    Color color,
  ) {
    canvas.save();
    canvas.translate(x, y);
    canvas.rotate(angle);

    final leafPath = Path();
    leafPath.moveTo(0, 0);
    leafPath.quadraticBezierTo(leafSize / 2, -leafSize / 3, leafSize, 0);
    leafPath.quadraticBezierTo(leafSize / 2, leafSize / 3, 0, 0);
    leafPath.close();

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawPath(leafPath, paint);
    canvas.restore();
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
          MaterialPageRoute<void>(
            builder: (context) => const LoginScreen(),
          ),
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

    // Responsive Top Wave Height for background elements spacing (~45% of screen height)
    final screenHeight = MediaQuery.of(context).size.height;
    final topPadding = screenHeight * 0.45;

    return GuestGuard(
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Stack(
            children: [
              // Wave curves & wavy lines in the top section
              Positioned.fill(
                child: CustomPaint(painter: WelcomeBackgroundPainter()),
              ),

              // Decorative Dot Grid (Top Right)
              Positioned(
                top: 55,
                right: 28,
                child: DotGrid(
                  rows: 4,
                  columns: 3,
                  color: AppColor.primary.withValues(alpha: 0.4),
                ),
              ),

              // World Map SVG Layer (Top Section)
              Positioned(
                top: 30,
                left: 20,
                right: 20,
                child: Opacity(
                  opacity: 0.12,
                  child: SvgPicture.asset(
                    'assets/world_map.svg',
                    height: 180,
                    fit: BoxFit.contain,
                  ),
                ),
              ),

              // Central App Icon Badge (12px rounded square)
              Positioned(
                top: screenHeight * 0.13,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: AppColor.primary.withValues(alpha: 0.18),
                          blurRadius: 20,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.asset(
                        'assets/icon.png',
                        height: 72,
                        width: 72,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Image.asset(
                          'assets/circlelogo.png',
                          height: 72,
                          width: 72,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // Main Foreground Content
              Positioned.fill(
                child: Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        padding: EdgeInsets.fromLTRB(24, topPadding, 24, 20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Welcoming text headers
                            if (hasWelcomePrefix) ...[
                              Text(
                                welcomePrefix,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.headingtext,
                                  fontFamily: 'Libre_Franklin',
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                restOfTitle.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.primary,
                                ),
                              ),
                            ] else ...[
                              Text(
                                titleText.toUpperCase(),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w500,
                                  color: AppColor.primary,
                                ),
                              ),
                            ],
                            const SizedBox(height: 14),

                            // Subtitle (constrained to wrap cleanly)
                            SizedBox(
                              width: 260,
                              child: Text(
                                AppConfigService.instance.translate(
                                  'welcome_subtitle',
                                  "World's First Community of Collaboration",
                                ),
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 15,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w500,
                                  height: 1.4,
                                  fontFamily: 'Libre_Franklin',
                                ),
                              ),
                            ),
                            const SizedBox(height: 14),

                            // Decorative divider line with blue center dot
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Container(
                                  width: 50,
                                  height: 1.2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        Colors.transparent,
                                        AppColor.primary.withValues(alpha: 0.3),
                                      ],
                                    ),
                                  ),
                                ),
                                Container(
                                  width: 7,
                                  height: 7,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColor.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Container(
                                  width: 50,
                                  height: 1.2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColor.primary.withValues(alpha: 0.3),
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

                    // Bottom Action Area (Buttons & Terms/Privacy Policy)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _buildLoginButton(context),
                          const SizedBox(height: 8),
                          _buildJoinButton(context),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.shield_outlined,
                                color: AppColor.primary,
                                size: 24,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFF475569),
                                      height: 1.4,
                                      fontFamily: 'Libre_Franklin',
                                    ),
                                    children: [
                                      const TextSpan(
                                        text: 'By continuing, you agree to our ',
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
