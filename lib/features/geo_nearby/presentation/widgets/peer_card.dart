import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:unity/features/geo_nearby/domain/entities/geo_peer.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/string_utils.dart';

class PeerCard extends StatelessWidget {
  final GeoPeer peer;
  final bool isSelected;
  final VoidCallback onTap;

  const PeerCard({
    super.key,
    required this.peer,
    this.isSelected = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? AppColor.primaryUltraLight : AppColor.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? AppColor.primary : AppColor.cardBorder,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: AppColor.cardShadow.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            // Profile Image with Online Indicator
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(30),
                  child: CachedNetworkImage(
                    imageUrl: peer.profilePhotoUrl ?? '',
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: AppColor.backgroundDark,
                      child: Icon(Icons.person, color: AppColor.textTertiary),
                    ),
                    errorWidget: (context, url, error) => Container(
                      color: AppColor.backgroundDark,
                      child: Icon(Icons.person, color: AppColor.textTertiary),
                    ),
                  ),
                ),
                Positioned(
                  right: 2,
                  bottom: 2,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: peer.connectionStatus == 'connected' ? AppColor.success : AppColor.textTertiary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            // User Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    StringUtils.capitalizeEachWord(peer.displayName),
                    style: AppTypography.cardTitle.copyWith(
                      color: AppColor.textHeading,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (peer.designation != null || peer.companyName != null)
                    Text(
                      '${peer.designation ?? ''}${peer.designation != null && peer.companyName != null ? ' at ' : ''}${peer.companyName ?? ''}',
                      style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  if ((peer.level4Category ?? peer.category ?? '').isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        peer.level4Category ?? peer.category ?? '',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColor.primary,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Icon(Icons.location_on, size: 12, color: AppColor.primary),
                      const SizedBox(width: 3),
                      Flexible(
                        child: Text(
                          '${peer.city != null && peer.city!.trim().isNotEmpty ? '${peer.city!.trim()} • ' : ''}${peer.distanceKm.toStringAsFixed(1)} KM away',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.w600,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  // Category (Level 4)
                  if (peer.category != null && peer.category!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      peer.category!.trim(),
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.w600,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  // Business Name (Company) & Designation
                  if (peer.companyName != null && peer.companyName!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      peer.companyName!.trim(),
                      style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (peer.designation != null && peer.designation!.trim().isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      peer.designation!.trim(),
                      style: AppTypography.bodySmall.copyWith(color: AppColor.textSecondary),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            // Action Button / Arrow
            Icon(
              Icons.chevron_right,
              color: isSelected ? AppColor.primary : AppColor.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
