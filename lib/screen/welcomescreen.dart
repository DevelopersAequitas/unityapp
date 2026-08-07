import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/screen/login_screen.dart';
import 'package:unity/features/auth/presentation/screens/register_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/screen/auth_guard.dart';

/// Decorative dot grid widget matching the mockup styling
class DotGrid extends StatelessWidget {
  final int rows;
  final int columns;
  final Color color;

  const DotGrid({
    super.key,
    this.rows = 4,
    this.columns = 3,
    this.color = const Color(0xFF4AA2FC),
  });

  @override
  Widget build(BuildContext context) {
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
                    color: color,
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

    // 1. Draw background top wave (Layer 1 - soft pastel blue, flatter arch)
    final path1 = Path();
    path1.moveTo(0, 0);
    path1.lineTo(0, size.height * 0.35);
    path1.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.28,
      size.width,
      size.height * 0.35,
    );
    path1.lineTo(size.width, 0);
    path1.close();

    paint.shader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        Color(0xFFE2EDF9), // Light pastel blue
        Color(0xFFD5E3F5),
      ],
    ).createShader(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.35),
    );
    canvas.drawPath(path1, paint);

    // 2. Draw foreground top wave (Layer 2 - slightly deeper light blue/lavender, flatter arch)
    final path2 = Path();
    path2.moveTo(0, 0);
    path2.lineTo(0, size.height * 0.31);
    path2.quadraticBezierTo(
      size.width * 0.5,
      size.height * 0.24,
      size.width,
      size.height * 0.31,
    );
    path2.lineTo(size.width, 0);
    path2.close();

    paint.shader = const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [
        Color(0xFFECEBFC), // Light lavender
        Color(0xFFDCDAFB), // Soft purple
      ],
    ).createShader(
      Rect.fromLTWH(0, 0, size.width, size.height * 0.31),
    );
    canvas.drawPath(path2, paint);

    // 3. Draw wavy lines on the left side (inside the top wave, in blue for contrast)
    final linePaint = Paint()
      ..color = const Color(0xFF0C46C4).withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    for (int i = 0; i < 3; i++) {
      final linePath = Path();
      final offsetX = i * 15.0;
      linePath.moveTo(-20 + offsetX, 0);
      linePath.cubicTo(
        35 + offsetX,
        size.height * 0.12,
        15 + offsetX,
        size.height * 0.24,
        -30 + offsetX,
        size.height * 0.35,
      );
      canvas.drawPath(linePath, linePaint);
    }

    // 4. Draw floating leaves/petals (scattered in the top wave, dark blue/purple for contrast)
    _drawLeaf(canvas, size.width * 0.15, size.height * 0.22, 24, 0.6, const Color(0xFF0C46C4).withValues(alpha: 0.6));
    _drawLeaf(canvas, size.width * 0.20, size.height * 0.09, 30, 0.3, const Color(0xFF5D3FD3).withValues(alpha: 0.7));
    _drawLeaf(canvas, size.width * 0.48, size.height * 0.16, 25, -0.4, const Color(0xFF0C46C4).withValues(alpha: 0.7));
    _drawLeaf(canvas, size.width * 0.60, size.height * 0.24, 22, -0.6, const Color(0xFF5D3FD3).withValues(alpha: 0.6));
    _drawLeaf(canvas, size.width * 0.78, size.height * 0.07, 34, 0.8, const Color(0xFF5D3FD3).withValues(alpha: 0.8));
    _drawLeaf(canvas, size.width * 0.88, size.height * 0.13, 28, -0.2, const Color(0xFF0C46C4).withValues(alpha: 0.8));

    // 5. Draw scattered white circular dots
    final dotPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    canvas.drawCircle(Offset(size.width * 0.12, size.height * 0.07), 3.0, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.25, size.height * 0.22), 3.5, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.32, size.height * 0.13), 4.0, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.53, size.height * 0.06), 3.0, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.66, size.height * 0.12), 3.0, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.72, size.height * 0.20), 4.5, dotPaint);
    canvas.drawCircle(Offset(size.width * 0.85, size.height * 0.09), 3.0, dotPaint);
  }

  void _drawLeaf(Canvas canvas, double x, double y, double leafSize, double angle, Color color) {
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
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C46C4).withValues(alpha: 0.20),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
        gradient: const LinearGradient(
          colors: [
            Color(0xFF0C46C4),
            Color(0xFF003AB6),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (context) => const LoginScreen(),
              ),
            );
          },
          child: const Center(
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned(
                    left: 20,
                    child: Icon(
                      Icons.person_outline,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  Text(
                    "Login",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Libre_Franklin',
                    ),
                  ),
                  Positioned(
                    right: 20,
                    child: Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildJoinButton(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF0C46C4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push<void>(
              context,
              MaterialPageRoute<void>(
                builder: (context) => const RegisterScreen(),
              ),
            );
          },
          child: Center(
            child: SizedBox(
              width: double.infinity,
              height: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Positioned(
                    left: 20,
                    child: Icon(
                      Icons.group_add_outlined,
                      color: Color(0xFF0C46C4),
                      size: 24,
                    ),
                  ),
                  Text(
                    AppConfigService.instance.translate('join_now', 'Join Now'),
                    style: const TextStyle(
                      color: Color(0xFF0C46C4),
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      fontFamily: 'Libre_Franklin',
                    ),
                  ),
                  const Positioned(
                    right: 20,
                    child: Icon(
                      Icons.arrow_forward,
                      color: Color(0xFF0C46C4),
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final titleText = AppConfigService.instance
        .translate('welcome_title', "Welcome to Peers Global");
    const welcomePrefix = "Welcome to";
    final hasWelcomePrefix =
        titleText.toLowerCase().startsWith(welcomePrefix.toLowerCase());
    final restOfTitle = hasWelcomePrefix
        ? titleText.substring(welcomePrefix.length).trim()
        : titleText;

    // Responsive Top Wave Height for background elements spacing
    final screenHeight = MediaQuery.of(context).size.height;
    final topPadding = screenHeight * 0.46;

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
                child: CustomPaint(
                  painter: WelcomeBackgroundPainter(),
                ),
              ),

              // Decorative Dot Grid (Top Right)
              Positioned(
                top: 55,
                right: 28,
                child: const DotGrid(rows: 4, columns: 3),
              ),

              // World Map SVG Layer (Top Section)
              Positioned(
                top: 40,
                left: 15,
                right: 15,
                child: Opacity(
                  opacity: 0.08,
                  child: SvgPicture.asset(
                    'assets/world_map.svg',
                    fit: BoxFit.contain,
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
                                style: const TextStyle(
                                  fontSize: 32,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0D2146),
                                  fontFamily: 'Libre_Franklin',
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                restOfTitle,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 38,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0C46C4),
                                  fontFamily: 'Libre_Franklin',
                                ),
                              ),
                            ] else ...[
                              Text(
                                titleText,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 36,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0C46C4),
                                  fontFamily: 'Libre_Franklin',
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
                            const SizedBox(height: 10),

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
                                        const Color(0xFF0C46C4)
                                            .withValues(alpha: 0.3),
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
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF0C46C4),
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                Container(
                                  width: 50,
                                  height: 1.2,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF0C46C4)
                                            .withValues(alpha: 0.3),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),

                            // Buttons
                            _buildLoginButton(context),
                            const SizedBox(height: 18),
                            _buildJoinButton(context),

                            // Spacer to offset content from bottom block
                            const SizedBox(height: 70),
                          ],
                        ),
                      ),
                    ),

                    // Terms and conditions block sits over the bottom pure white background
                    Padding(
                      padding: const EdgeInsets.fromLTRB(28, 0, 28, 35),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.shield_outlined,
                            color: Color(0xFF0C46C4),
                            size: 28,
                          ),
                          const SizedBox(width: 12),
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
                                    style: const TextStyle(
                                      color: Color(0xFF0C46C4),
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
                                    style: const TextStyle(
                                      color: Color(0xFF0C46C4),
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
