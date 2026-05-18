import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';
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
    final dateFormat = DateFormat('MMM dd, yyyy');
    final hasDates =
        profile.membershipStartsAt != null || profile.membershipEndsAt != null;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(16),
        vertical: scaleFor(hasDates ? 16 : 12),
      ),
      decoration: BoxDecoration(
        color: AppColor.background,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        border: Border.all(color: AppColor.borderLight),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.verified_user_outlined,
                size: scaleFor(20),
                color: AppColor.primary,
              ),
              SizedBox(width: scaleFor(12)),
              Expanded(
                child: RichText(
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
                          fontWeight: FontWeight.w700,
                          fontSize: scaleFor(14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (hasDates) ...[
            SizedBox(height: scaleFor(16)),
            const Divider(height: 1, color: AppColor.borderLight),
            SizedBox(height: scaleFor(16)),
            Row(
              children: [
                if (profile.membershipStartsAt != null)
                  Expanded(
                    child: _buildDateInfo(
                      'Joined On',
                      dateFormat.format(profile.membershipStartsAt!),
                      Icons.calendar_today_outlined,
                    ),
                  ),
                if (profile.membershipStartsAt != null &&
                    profile.membershipEndsAt != null)
                  Container(
                    height: scaleFor(30),
                    width: 1,
                    color: AppColor.borderLight,
                    margin: EdgeInsets.symmetric(horizontal: scaleFor(16)),
                  ),
                if (profile.membershipEndsAt != null)
                  Expanded(
                    child: _buildDateInfo(
                      'Expires On',
                      dateFormat.format(profile.membershipEndsAt!),
                      Icons.event_busy_outlined,
                      isExpiry: true,
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDateInfo(
    String label,
    String date,
    IconData icon, {
    bool isExpiry = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: scaleFor(14), color: AppColor.textSecondary),
            SizedBox(width: scaleFor(6)),
            Text(
              label,
              style: TextStyle(
                fontSize: scaleFor(11),
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        SizedBox(height: scaleFor(4)),
        Text(
          date,
          style: TextStyle(
            fontSize: scaleFor(13),
            color: isExpiry ? Colors.orange.shade800 : AppColor.textHeading,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
