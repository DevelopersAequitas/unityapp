import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class PremiumFeaturesList extends StatelessWidget {
  const PremiumFeaturesList({super.key});

  @override
  Widget build(BuildContext context) {
    final features = [
      const _FeatureItem(
        icon: Iconsax.people,
        title: "All Activities Unlocked",
        description: "Attend events, request P2P meetings, and participate in deals.",
      ),
      const _FeatureItem(
        icon: Iconsax.scan_barcode,
        title: "Scan & Connect Profiles",
        description: "Seamlessly scan other peers' QR codes to connect instantly.",
      ),
      const _FeatureItem(
        icon: Iconsax.location,
        title: "Nearby Collaborations",
        description: "Find and engage with peers close to your geographical location.",
      ),
      const _FeatureItem(
        icon: Iconsax.ranking,
        title: "Leaderboard & Stats",
        description: "Track your real-time impact score, coins earned, and milestones.",
      ),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColor.cardBackground,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppColor.postpaidBorder,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              "Benefits Included",
              style: AppTypography.bodyLarge.copyWith(
                color: AppColor.textHeading,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          ...features.map((feature) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: AppColor.primary.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      feature.icon,
                      color: AppColor.primary,
                      size: 16,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          feature.title,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          feature.description,
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),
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
