import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/features/profile/domain/entities/profile_entity.dart';

class ProfileInfoSection extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileInfoSection({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                profile.fullName,
                style: AppTypography.h2.copyWith(
                  color: AppColor.textHeading,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            // if (profile.membershipStatus != null) _buildMemberBadge(),
          ],
        ),
        if (profile.designation != null || profile.companyName != null)
          Padding(
            padding: EdgeInsets.only(top: scaleFor(4)),
            child: Text(
              _buildDesignationText(),
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textTertiary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
        if (profile.bio.isNotEmpty)
          Padding(
            padding: EdgeInsets.only(top: scaleFor(12)),
            child: Text(
              profile.bio,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColor.textPrimary,
              ),
            ),
          ),
        if (profile.location != null)
          Padding(
            padding: EdgeInsets.only(top: scaleFor(12)),
            child: Row(
              children: [
                Icon(
                  Icons.location_on_outlined,
                  size: scaleFor(16),
                  color: AppColor.textSecondary,
                ),
                SizedBox(width: scaleFor(4)),
                Text(
                  profile.location!,
                  style: AppTypography.caption.copyWith(
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  String _buildDesignationText() {
    final des = profile.designation;
    final com = profile.companyName;
    if (des != null && com != null) return '$des at $com';
    return des ?? com ?? '';
  }
}
