import 'package:flutter/material.dart';
import 'package:unity_app/core/router/app_router.dart';
import 'package:unity_app/core/theme/app_color.dart';
import 'package:unity_app/core/utils/media_url_utils.dart';
import 'package:unity_app/core/widgets/app_avatar.dart';
import 'package:unity_app/features/home/presentation/widgets/feed_cards/theme/timeline_card_theme.dart';
import 'package:unity_app/features/profile/domain/entities/profile_entity.dart';

class RecordIntroVideoFeedCard extends StatelessWidget {
  final ProfileEntity profile;
  final VoidCallback? onRecordTap;
  final VoidCallback? onWatchExamplesTap;

  const RecordIntroVideoFeedCard({
    super.key,
    required this.profile,
    this.onRecordTap,
    this.onWatchExamplesTap,
  });

  void _handleRecord(BuildContext context) {
    if (onRecordTap != null) {
      onRecordTap!();
    } else {
      Navigator.pushNamed(
        context,
        AppRoutes.editMediaPortfolio,
        arguments: {
          'profile': profile,
          'openUploadShort': true,
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = dark ? AppColor.darkTextPrimary : AppColor.lightTextPrimary;
    final secondaryColor = dark ? AppColor.darkTextSecondary : AppColor.lightTextSecondary;
    final borderColor = dark ? AppColor.darkBorder : AppColor.lightBorder;
    final name = profile.displayName.trim().isNotEmpty
        ? profile.displayName.trim()
        : 'Your';
    final identity = [
      if (profile.designation?.trim().isNotEmpty == true)
        profile.designation!.trim(),
      if (profile.companyName?.trim().isNotEmpty == true)
        profile.companyName!.trim(),
    ].join(' · ');
    final photoUrl = MediaUrlUtils.resolve(profile.profilePhotoUrl);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      decoration: BoxDecoration(
        color: dark ? AppColor.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? 0.18 : 0.035),
            blurRadius: 7,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset(
                'assets/logo/peers_global_logo.png',
                width: 30,
                height: 30,
                cacheWidth: 120,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 7),
              Text(
                'Video Showcase',
                style: TextStyle(
                  color: titleColor,
                  fontFamily: 'Inter',
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          Divider(height: 10, color: borderColor),
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              AppAvatar(
                imageUrl: photoUrl,
                name: profile.displayName,
                size: 72,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$name, introduce your business',
                      style: TextStyle(
                        color: titleColor,
                        fontFamily: 'Inter',
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        height: 1.12,
                      ),
                    ),
                    if (identity.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        identity,
                        style: TextStyle(
                          color: secondaryColor,
                          fontSize: 11.5,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Say hello to your PeersGlobal community. Share what you do and the kind of peers you would love to meet.',
            style: TextStyle(
              color: secondaryColor,
              fontFamily: 'Inter',
              fontSize: 12,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 11),
          SizedBox(
            width: double.infinity,
            height: 38,
            child: ElevatedButton.icon(
              onPressed: () => _handleRecord(context),
              icon: const Icon(Icons.videocam_rounded, size: 18),
              label: const Text('Record intro'),
              style: ElevatedButton.styleFrom(
                backgroundColor: TimelineCardTheme.actionBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 31,
            child: TextButton(
              onPressed: onWatchExamplesTap ??
                  () => Navigator.pushNamed(context, AppRoutes.shorts),
              style: TextButton.styleFrom(
                foregroundColor: TimelineCardTheme.actionBlue,
                padding: EdgeInsets.zero,
                textStyle: const TextStyle(
                  fontFamily: 'Inter',
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Watch peer intros'),
            ),
          ),
        ],
      ),
    );
  }
}
