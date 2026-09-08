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
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 5.0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14.0),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14.0),
          child: Container(
            padding: const EdgeInsets.all(12.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14.0),
              border: Border.all(
                color: AppColor.cardBorder.withValues(alpha: 0.8),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.025),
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
                  radius: 23.0,
                  backgroundColor: AppColor.primaryUltraLight,
                  backgroundImage: hasPhoto
                      ? NetworkImage(peer.profilePhotoUrl!)
                      : null,
                  child: !hasPhoto
                      ? Text(
                          peer.fullName.isNotEmpty
                              ? peer.fullName[0].toUpperCase()
                              : 'P',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                            fontSize: 15.0,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 11.0),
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
                              style: AppTypography.cardTitle.copyWith(
                                color: AppColor.textHeading,
                                fontWeight: FontWeight.w700,
                                fontSize: 14.5,
                                letterSpacing: -0.2,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 6.0),
                          if (peer.isPendingApproval)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFFFBEB),
                                borderRadius: BorderRadius.circular(6.0),
                                border: Border.all(
                                  color: const Color(0xFFFDE68A),
                                  width: 0.6,
                                ),
                              ),
                              child: Text(
                                'Pending Approval',
                                style: AppTypography.captionSmall.copyWith(
                                  color: const Color(0xFFB45309),
                                  fontWeight: FontWeight.w600,
                                  fontSize: 9.5,
                                ),
                              ),
                            )
                          else
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7.0,
                                vertical: 2.0,
                              ),
                              decoration: BoxDecoration(
                                color: AppColor.primaryUltraLight,
                                borderRadius: BorderRadius.circular(6.0),
                                border: Border.all(
                                  color: AppColor.primary.withValues(alpha: 0.2),
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                peer.membershipStatusLabel,
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColor.primary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 9.5,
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
                              size: 11.5,
                              color: AppColor.textTertiary,
                            ),
                            const SizedBox(width: 3.0),
                            Expanded(
                              child: Text(
                                peer.city!.trim(),
                                style: AppTypography.caption.copyWith(
                                  color: AppColor.textSecondary,
                                  fontSize: 11.5,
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
                            fontSize: 12.0,
                            height: 1.3,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (peer.level4Category != null &&
                          peer.level4Category!.isNotEmpty) ...[
                        const SizedBox(height: 3.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.0,
                            vertical: 1.5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.primaryUltraLight.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(4.0),
                          ),
                          child: Text(
                            peer.level4Category!,
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColor.primary,
                              fontWeight: FontWeight.w600,
                              fontSize: 10.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      const SizedBox(height: 7.0),
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7.0,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(6.0),
                              border: Border.all(
                                color: const Color(0xFFFDE68A),
                                width: 0.6,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset(
                                  'assets/coin.png',
                                  width: 12.5,
                                  height: 12.5,
                                  fit: BoxFit.contain,
                                ),
                                const SizedBox(width: 4.0),
                                Text(
                                  '${peer.coinsBalance} Coins',
                                  style: AppTypography.captionSmall.copyWith(
                                    color: const Color(0xFFB45309),
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8.0),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7.0,
                              vertical: 2.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColor.primaryUltraLight.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(6.0),
                              border: Border.all(
                                color: AppColor.primary.withValues(alpha: 0.18),
                                width: 0.6,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Iconsax.status_up,
                                  size: 12.0,
                                  color: AppColor.primary,
                                ),
                                const SizedBox(width: 4.0),
                                Text(
                                  '${peer.totalLifeImpact} Impact',
                                  style: AppTypography.captionSmall.copyWith(
                                    color: AppColor.primary,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4.0),
                Icon(
                  Iconsax.arrow_right_3,
                  size: 14.0,
                  color: AppColor.textTertiary.withValues(alpha: 0.6),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

