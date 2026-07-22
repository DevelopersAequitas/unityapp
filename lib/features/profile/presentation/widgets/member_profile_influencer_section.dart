import 'package:flutter/material.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/features/profile/presentation/screens/member_profile_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/utils/media_url_utils.dart';

class MemberProfileInfluencerSection extends StatelessWidget {
  final ProfileEntity member;

  const MemberProfileInfluencerSection({super.key, required this.member});

  @override
  Widget build(BuildContext context) {
    if (member.introducerName == null ||
        member.introducerName!.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    final avatarUrl = MediaUrlUtils.resolveMediaUrl(member.introducerAvatar);
    final hasAvatar = avatarUrl.isNotEmpty;
    final name = member.introducerName!.trim();

    final count = member.lifeImpactedCount > 0 ? member.lifeImpactedCount : 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 6.0),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16.0),
        child: InkWell(
          onTap: () {
            if (member.introducerId != null &&
                member.introducerId!.isNotEmpty &&
                member.introducerId != member.id) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      MemberProfileScreen(memberId: member.introducerId!),
                ),
              );
            }
          },
          borderRadius: BorderRadius.circular(16.0),
          child: Container(
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: AppColor.primaryUltraLight, width: 1.5),
              boxShadow: [
                BoxShadow(
                  color: AppColor.primary.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.stars_rounded, size: 16.0, color: AppColor.primary),
                    const SizedBox(width: 6.0),
                    Text(
                      'INFLUENCERS',
                      style: AppTypography.caption.copyWith(
                        color: AppColor.primary,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.1,
                        fontSize: 11.0,
                      ),
                    ),
                    const SizedBox(width: 8.0),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 2.0,
                      ),
                      decoration: BoxDecoration(
                        color: AppColor.primaryUltraLight,
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                          color: AppColor.primary.withValues(alpha: 0.2),
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        '$count',
                        style: AppTypography.caption.copyWith(
                          color: AppColor.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 11.0,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10.0),
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22.0,
                      backgroundColor: AppColor.primaryUltraLight,
                      backgroundImage: hasAvatar ? NetworkImage(avatarUrl) : null,
                      child: !hasAvatar
                          ? Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'I',
                              style: AppTypography.headingMedium.copyWith(
                                color: AppColor.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColor.textPrimary,
                              fontWeight: FontWeight.bold,
                              fontSize: 14.0,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (member.introducerDesignation != null &&
                              member.introducerDesignation!.isNotEmpty) ...[
                            const SizedBox(height: 2.0),
                            Text(
                              [
                                    member.introducerDesignation,
                                    member.introducerCompany,
                                  ]
                                  .where((e) => e != null && e.isNotEmpty)
                                  .join(' at '),
                              style: AppTypography.caption.copyWith(
                                color: AppColor.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (member.introducerId != null &&
                        member.introducerId!.isNotEmpty)
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14.0,
                        color: AppColor.textSecondary,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
