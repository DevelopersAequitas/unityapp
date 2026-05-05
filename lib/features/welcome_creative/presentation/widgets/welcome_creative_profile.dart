import 'package:flutter/material.dart';
import 'package:sizer/sizer.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:iconsax/iconsax.dart';

class WelcomeCreativeProfile extends StatelessWidget {
  final String memberName;
  final String? avatarUrl;
  final Color ringColor;

  const WelcomeCreativeProfile({
    super.key,
    required this.memberName,
    this.avatarUrl,
    required this.ringColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Profile Image Section
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: ringColor, width: 3),
          ),
          child: CircleAvatar(
            radius: 50,
            backgroundColor: Colors.white.withValues(alpha: 0.1),
            backgroundImage: (avatarUrl != null && avatarUrl!.startsWith('http'))
                ? NetworkImage(avatarUrl!)
                : null,
            child: (avatarUrl == null || !avatarUrl!.startsWith('http'))
                ? Text(
                    memberName.isNotEmpty ? memberName[0].toUpperCase() : 'P',
                    style: AppTypography.headingLarge.copyWith(
                      color: Colors.white,
                      fontSize: 28.sp,
                      fontWeight: FontWeight.w900,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 16),
        // Name
        Text(
          memberName,
          style: AppTypography.h3.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 20.sp,
          ),
        ),
        const SizedBox(height: 12),
        // Tag
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Iconsax.verify5, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Text(
                'Proud Peer',
                style: AppTypography.label.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1,
                  fontSize: 9.sp,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
