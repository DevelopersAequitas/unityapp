import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';

import 'package:unity/constants/app_assets.dart';
import 'package:unity/theme/typography/app_typography.dart';

class WelcomeCreativeHeader extends StatelessWidget {
  const WelcomeCreativeHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Top Logo + Branding
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: AppAssets.getDynamicLogo(
            height: 40,
            fit: BoxFit.contain,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Community of Collaboration',
          style: AppTypography.captionSmall.copyWith(
            color: Colors.white.withValues(alpha: 0.8),
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
            fontSize: 10.0,
          ),
        ),
        const SizedBox(height: 24),
        // Main Line
        Text(
          'Welcome to the World’s First\nCommunity of Collaboration',
          textAlign: TextAlign.center,
          style: AppTypography.headingLarge.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 22.0,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

