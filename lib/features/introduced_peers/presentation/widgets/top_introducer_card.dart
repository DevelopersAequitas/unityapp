import 'package:flutter/material.dart';
import 'package:unity/features/introduced_peers/domain/entities/top_introducer_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class TopIntroducerCard extends StatelessWidget {
  final TopIntroducerEntity item;

  const TopIntroducerCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final hasPhoto = item.profilePhotoImage != null &&
        item.profilePhotoImage!.trim().isNotEmpty;

    final isTop3 = item.rank <= 3;
    Color rankBg;
    Color rankTextColor;
    if (item.rank == 1) {
      rankBg = Colors.amber.shade100;
      rankTextColor = Colors.amber.shade900;
    } else if (item.rank == 2) {
      rankBg = Colors.grey.shade200;
      rankTextColor = Colors.grey.shade800;
    } else if (item.rank == 3) {
      rankBg = Colors.deepOrange.shade100;
      rankTextColor = Colors.deepOrange.shade900;
    } else {
      rankBg = AppColor.backgroundLight;
      rankTextColor = AppColor.textSecondary;
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(
          color: isTop3
              ? rankBg
              : AppColor.borderLight.withValues(alpha: 0.8),
          width: isTop3 ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          // Rank Badge
          Container(
            width: 32.0,
            height: 32.0,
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
              ),
            ),
          ),
          const SizedBox(width: 12.0),
          // Photo
          CircleAvatar(
            radius: 22.0,
            backgroundColor: AppColor.primaryUltraLight,
            backgroundImage:
                hasPhoto ? NetworkImage(item.profilePhotoImage!) : null,
            child: !hasPhoto
                ? Text(
                    item.fullName.isNotEmpty
                        ? item.fullName[0].toUpperCase()
                        : 'M',
                    style: AppTypography.headingMedium.copyWith(
                      color: AppColor.primary,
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
                  item.fullName,
                  style: AppTypography.headingMedium.copyWith(
                    color: AppColor.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (item.business != null && item.business!.isNotEmpty) ...[
                  const SizedBox(height: 2.0),
                  Text(
                    item.business!,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColor.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8.0),
          // Count pill
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 6.0),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${item.introducedMembersCount}',
                  style: AppTypography.label.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Introduced',
                  style: AppTypography.caption.copyWith(
                    color: AppColor.primary,
                    fontSize: 9.0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
