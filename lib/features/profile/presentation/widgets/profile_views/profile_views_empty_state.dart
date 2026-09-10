import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class ProfileViewsEmptyState extends StatelessWidget {
  final bool isSearching;

  const ProfileViewsEmptyState({
    super.key,
    required this.isSearching,
  });

  @override
  Widget build(BuildContext context) {
    final title = isSearching
        ? AppConfigService.instance.translate(
            'no_matching_views_title',
            'No Matching Profile Views',
          )
        : AppConfigService.instance.translate(
            'no_views_yet_title',
            'No Profile Views Yet',
          );

    final message = isSearching
        ? AppConfigService.instance.translate(
            'no_matching_views_desc',
            'Try adjusting your search query or filter options.',
          )
        : AppConfigService.instance.translate(
            'no_views_yet_desc',
            'When other peers view your profile, they will appear here in real time with their profile details.',
          );

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 40.0, horizontal: 24.0),
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: AppColor.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSearching ? Iconsax.search_status : Iconsax.eye_slash,
              size: 40.0,
              color: AppColor.primary.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 16.0),
          Text(
            title,
            style: AppTypography.headingMedium.copyWith(
              color: AppColor.textHeading,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8.0),
          Text(
            message,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColor.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
