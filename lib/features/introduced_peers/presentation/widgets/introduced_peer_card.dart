import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/introduced_peers/domain/entities/introduced_peer_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class IntroducedPeerCard extends StatelessWidget {
  final IntroducedPeerEntity peer;
  final VoidCallback? onTap;

  const IntroducedPeerCard({super.key, required this.peer, this.onTap});

  @override
  Widget build(BuildContext context) {
    final hasPhoto =
        peer.profilePhotoUrl != null && peer.profilePhotoUrl!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12.0),
          child: Container(
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12.0),
              border: Border.all(
                color: AppColor.borderLight.withValues(alpha: 0.8),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8.0,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Profile Photo
                CircleAvatar(
                  radius: 26.0,
                  backgroundColor: AppColor.primaryUltraLight,
                  backgroundImage: hasPhoto
                      ? NetworkImage(peer.profilePhotoUrl!)
                      : null,
                  child: !hasPhoto
                      ? Text(
                          peer.fullName.isNotEmpty
                              ? peer.fullName[0].toUpperCase()
                              : 'P',
                          style: AppTypography.headingMedium.copyWith(
                            color: AppColor.primary,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12.0),
                // Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              peer.fullName,
                              style: AppTypography.headingMedium.copyWith(
                                color: AppColor.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (peer.isPendingApproval)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6.0),
                                border: Border.all(
                                  color: Colors.orange.withValues(alpha: 0.4),
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                'Pending Approval',
                                style: AppTypography.caption.copyWith(
                                  color: Colors.orange.shade800,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10.0,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.primaryUltraLight,
                                borderRadius: BorderRadius.circular(6.0),
                              ),
                              child: Text(
                                peer.membershipStatusLabel,
                                style: AppTypography.caption.copyWith(
                                  color: AppColor.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 10.0,
                                ),
                              ),
                            ),
                        ],
                      ),
                      if (peer.city != null && peer.city!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2.0),
                        Row(
                          children: [
                            Icon(
                              Iconsax.location,
                              size: 11.0,
                              color: AppColor.textSecondary,
                            ),
                            const SizedBox(width: 3.0),
                            Expanded(
                              child: Text(
                                peer.city!.trim(),
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColor.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                      if (peer.designation.isNotEmpty ||
                          peer.companyName.isNotEmpty) ...[
                        const SizedBox(height: 2.0),
                        Text(
                          [
                            peer.designation,
                            peer.companyName,
                          ].where((e) => e.isNotEmpty).join(' • '),
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColor.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (peer.level4Category != null &&
                          peer.level4Category!.isNotEmpty) ...[
                        const SizedBox(height: 4.0),
                        Text(
                          peer.level4Category!,
                          style: AppTypography.caption.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 8.0),
                      Row(
                        children: [
                          Image.asset(
                            'assets/coin.png',
                            width: 15.0,
                            height: 15.0,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 4.0),
                          Text(
                            'Coins: ${peer.coinsBalance}',
                            style: AppTypography.caption.copyWith(
                              color: AppColor.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(width: 14.0),
                          Icon(
                            Iconsax.status_up,
                            size: 14.0,
                            color: AppColor.primary,
                          ),
                          const SizedBox(width: 4.0),
                          Text(
                            'Impact: ${peer.totalLifeImpact}',
                            style: AppTypography.caption.copyWith(
                              color: AppColor.textSecondary,
                              fontWeight: FontWeight.w500,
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
        ),
      ),
    );
  }
}
