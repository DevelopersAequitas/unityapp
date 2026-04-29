import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileMembershipRow extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;

  const ProfileMembershipRow({
    super.key,
    required this.profile,
    required this.scaleFor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(12),
      ),
      decoration: BoxDecoration(
        color: AppColor.backgroundDark,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Row(
        children: [
          Icon(
            Icons.verified_user_outlined,
            size: scaleFor(20),
            color: AppColor.primary,
          ),
          SizedBox(width: scaleFor(12)),
          RichText(
            text: TextSpan(
              style: AppTypography.bodySmall,
              children: [
                TextSpan(
                  text: 'Membership  |  ',
                  style: TextStyle(color: AppColor.textSecondary),
                ),
                TextSpan(
                  text: profile.membershipStatus ?? 'Only unity peer',
                  style: TextStyle(
                    color: AppColor.textHeading,
                    fontWeight: FontWeight.w600,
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
