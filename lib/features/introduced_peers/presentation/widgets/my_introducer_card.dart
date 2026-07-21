import 'package:flutter/material.dart';
import 'package:unity/features/introduced_peers/domain/entities/introducer_entity.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class MyIntroducerCard extends StatelessWidget {
  final IntroducerEntity? introducer;

  const MyIntroducerCard({super.key, this.introducer});

  @override
  Widget build(BuildContext context) {
    if (introducer == null) {
      return Container(
        margin: const EdgeInsets.all(20.0),
        padding: const EdgeInsets.all(24.0),
        decoration: BoxDecoration(
          color: AppColor.backgroundLight,
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: AppColor.borderLight,
            width: 1.0,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: AppColor.primaryUltraLight,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.person_add_disabled_rounded,
                size: 36.0,
                color: AppColor.primary,
              ),
            ),
            const SizedBox(height: 16.0),
            Text(
              'No Introducer Set',
              style: AppTypography.headingMedium.copyWith(
                color: AppColor.textPrimary,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              'No member has been recorded as your introducer yet. If you were introduced by a peer, ask them to submit your introduction.',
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

    final hasPhoto = introducer!.profilePhotoUrl != null &&
        introducer!.profilePhotoUrl!.trim().isNotEmpty;

    return Container(
      margin: const EdgeInsets.all(16.0),
      padding: const EdgeInsets.all(20.0),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: AppColor.primaryUltraLight,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColor.primary.withValues(alpha: 0.08),
            blurRadius: 16.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 4.0),
            decoration: BoxDecoration(
              color: AppColor.primaryUltraLight,
              borderRadius: BorderRadius.circular(20.0),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.stars_rounded, size: 14.0, color: AppColor.primary),
                const SizedBox(width: 4.0),
                Text(
                  'Your Introducer',
                  style: AppTypography.caption.copyWith(
                    color: AppColor.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16.0),
          CircleAvatar(
            radius: 40.0,
            backgroundColor: AppColor.primaryUltraLight,
            backgroundImage:
                hasPhoto ? NetworkImage(introducer!.profilePhotoUrl!) : null,
            child: !hasPhoto
                ? Text(
                    introducer!.fullName.isNotEmpty
                        ? introducer!.fullName[0].toUpperCase()
                        : 'I',
                    style: AppTypography.headingLarge.copyWith(
                      color: AppColor.primary,
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 12.0),
          Text(
            introducer!.fullName,
            style: AppTypography.headingMedium.copyWith(
              color: AppColor.textPrimary,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (introducer!.designation.isNotEmpty ||
              introducer!.companyName.isNotEmpty) ...[
            const SizedBox(height: 4.0),
            Text(
              [introducer!.designation, introducer!.companyName]
                  .where((e) => e.isNotEmpty)
                  .join(' • '),
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
          if (introducer!.city != null && introducer!.city!.isNotEmpty) ...[
            const SizedBox(height: 6.0),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: 14.0,
                  color: AppColor.textTertiary,
                ),
                const SizedBox(width: 2.0),
                Text(
                  introducer!.city!,
                  style: AppTypography.caption.copyWith(
                    color: AppColor.textTertiary,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
