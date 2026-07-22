import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';

class TopIntroducerCard extends StatelessWidget {
  final TopIntroducerEntity item;
  final VoidCallback? onTap;

  const TopIntroducerCard({
    super.key,
    required this.item,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final photoUrl = item.profilePhotoImage != null &&
            item.profilePhotoImage!.trim().isNotEmpty
        ? MediaUrlUtils.resolveMediaUrl(item.profilePhotoImage!)
        : '';

    final isTop3 = item.rank <= 3;
    Color rankBg;
    Color rankTextColor;
    if (item.rank == 1) {
      rankBg = const Color(0xFFFEF3C7);
      rankTextColor = const Color(0xFFD97706);
    } else if (item.rank == 2) {
      rankBg = const Color(0xFFF1F5F9);
      rankTextColor = const Color(0xFF475569);
    } else if (item.rank == 3) {
      rankBg = const Color(0xFFFFEDD5);
      rankTextColor = const Color(0xFFC2410C);
    } else {
      rankBg = AppColor.backgroundLight;
      rankTextColor = AppColor.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: Container(
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: isTop3
                    ? rankTextColor.withValues(alpha: 0.35)
                    : AppColor.borderLight,
                width: isTop3 ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Rank Badge
                Container(
                  width: 34.0,
                  height: 34.0,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: rankBg,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '#${item.rank}',
                    style: AppTypography.labelMedium.copyWith(
                      color: rankTextColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.0,
                    ),
                  ),
                ),
                const SizedBox(width: 12.0),
                // Photo
                CircleAvatar(
                  radius: 24.0,
                  backgroundColor: AppColor.primary.withAlpha(25),
                  backgroundImage:
                      photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                  child: photoUrl.isEmpty
                      ? Text(
                          item.fullName.isNotEmpty
                              ? item.fullName[0].toUpperCase()
                              : 'M',
                          style: AppTypography.headingMedium.copyWith(
                            color: AppColor.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12.0),
                // Info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.fullName.toUpperCase(),
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColor.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14.0,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (item.designation != null &&
                          item.designation!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2.0),
                        Text(
                          item.designation!.trim(),
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary,
                            fontSize: 12.0,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (item.business != null &&
                          item.business!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2.0),
                        Text(
                          item.business!.trim(),
                          style: AppTypography.caption.copyWith(
                            color: AppColor.textSecondary,
                            fontSize: 12.0,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (item.city != null &&
                          item.city!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2.0),
                        Row(
                          children: [
                            Icon(
                              Iconsax.location,
                              size: 12.0,
                              color: AppColor.textSecondary,
                            ),
                            const SizedBox(width: 3.0),
                            Flexible(
                              child: Text(
                                item.city!.trim(),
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
                    ],
                  ),
                ),
                const SizedBox(width: 10.0),
                // Count pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 8.0,
                  ),
                  decoration: BoxDecoration(
                    color: AppColor.primaryUltraLight,
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${item.introducedMembersCount}',
                        style: AppTypography.label.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 15.0,
                        ),
                      ),
                      Text(
                        'Referrals',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.primary,
                          fontSize: 10.0,
                          fontWeight: FontWeight.w600,
                        ),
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
