import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/welcome_creative/presentation/widgets/welcome_creative_header.dart';
import 'package:unity/features/welcome_creative/presentation/widgets/welcome_creative_profile.dart';
import 'package:unity/features/welcome_creative/presentation/widgets/welcome_creative_footer.dart';

class WelcomeCreativeCard extends StatelessWidget {
  final String memberName;
  final String membershipTier;
  final String? avatarUrl;

  const WelcomeCreativeCard({
    super.key,
    required this.memberName,
    required this.membershipTier,
    this.avatarUrl,
    // Note: designation and companyName are removed from visual as per user request
    String? designation,
    String? companyName,
  });

  bool get _isChartered => membershipTier.toLowerCase().contains('charter');

  List<Color> get _gradientColors => _isChartered
      ? const [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)]
      : const [Color(0xFF0D3157), Color(0xFF0047AB), Color(0xFF1A6DD4)];

  Color get _shadowColor => _isChartered
      ? const Color(0xFF0F3460).withValues(alpha: 0.45)
      : AppColor.primary.withValues(alpha: 0.35);

  Color get _avatarRingColor => _isChartered
      ? const Color(0xFFD4AF37).withValues(alpha: 0.8)
      : Colors.white.withValues(alpha: 0.6);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _gradientColors,
        ),
        boxShadow: [
          BoxShadow(
            color: _shadowColor,
            blurRadius: 30,
            offset: const Offset(0, 15),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Decorative Background Shapes
          Positioned(
            top: -50,
            right: -50,
            child: _decorCircle(180, Colors.white.withValues(alpha: 0.07)),
          ),
          Positioned(
            bottom: -70,
            left: -70,
            child: _decorCircle(220, Colors.white.withValues(alpha: 0.05)),
          ),

          // Main Content
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const WelcomeCreativeHeader(),
                  const SizedBox(height: 40),
                  WelcomeCreativeProfile(
                    memberName: memberName,
                    avatarUrl: avatarUrl,
                    ringColor: _avatarRingColor,
                  ),
                  const SizedBox(height: 40),
                  const WelcomeCreativeFooter(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _decorCircle(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: color),
    );
  }
}
