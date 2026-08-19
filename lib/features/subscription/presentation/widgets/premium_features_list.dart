import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

import 'package:unity/services/app_config_service.dart';

class PremiumFeaturesList extends StatelessWidget {
  const PremiumFeaturesList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final features = [
      const _FeatureItem(
        icon: Iconsax.people,
        title: "All Network Activities Unlocked",
        description: "Attend exclusive events, request P2P meetings & deals.",
      ),
      if (AppConfigService.instance.isFeatureEnabled('qr_scan'))
        const _FeatureItem(
          icon: Iconsax.scan_barcode,
          title: "Instant QR Profile Scanning",
          description: "Seamlessly scan and save peer connections instantly.",
        ),
      if (AppConfigService.instance.isFeatureEnabled('geo_nearby'))
        const _FeatureItem(
          icon: Iconsax.location,
          title: "Geo Nearby Collaborations",
          description: "Discover and connect with peers in your immediate area.",
        ),
      if (AppConfigService.instance.isFeatureEnabled('leaderboard'))
        const _FeatureItem(
          icon: Iconsax.ranking,
          title: "Leaderboard & Real-time Stats",
          description: "Track your impact score, earned coins, and rank.",
        ),
    ];

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: theme.colorScheme.outlineVariant,
        ),
      ),
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // MD3 Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColor.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Iconsax.crown,
                    color: AppColor.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Pro Membership Benefits",
                      style: AppTypography.titleSmall.bold.copyWith(
                        color: AppColor.textHeading,
                      ),
                    ),
                    Text(
                      "Included with your Global Peer Pro pass",
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: features.asMap().entries.map((entry) {
                final idx = entry.key;
                final feature = entry.value;
                final isLast = idx == features.length - 1;

                return Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          feature.icon,
                          color: AppColor.primary,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              feature.title,
                              style: AppTypography.bodySmall.bold.copyWith(
                                color: AppColor.textHeading,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              feature.description,
                              style: AppTypography.captionSmall.copyWith(
                                color: AppColor.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final String title;
  final String description;

  const _FeatureItem({
    required this.icon,
    required this.title,
    required this.description,
  });
}
