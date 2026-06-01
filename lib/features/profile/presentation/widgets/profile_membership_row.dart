import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileMembershipRow extends StatelessWidget {
  final ProfileEntity profile;
  final double Function(double) scaleFor;
  final VoidCallback? onRenewPressed;

  const ProfileMembershipRow({
    super.key,
    required this.profile,
    required this.scaleFor,
    this.onRenewPressed,
  });

  bool get isExpired {
    if (profile.membershipStatus?.toLowerCase() == 'expired') return true;
    if (profile.membershipEndsAt != null &&
        profile.membershipEndsAt!.isBefore(DateTime.now())) {
      return true;
    }
    return false;
  }

  bool get isFree {
    if (profile.membershipEndsAt != null &&
        profile.membershipEndsAt!.isAfter(DateTime.now())) {
      return false;
    }
    final status = profile.membershipStatus?.toLowerCase();
    return status != 'member' && status != 'active';
  }

  bool get isNearExpiry {
    if (profile.membershipEndsAt == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endsAt = DateTime(
      profile.membershipEndsAt!.year,
      profile.membershipEndsAt!.month,
      profile.membershipEndsAt!.day,
    );
    final difference = endsAt.difference(today).inDays;
    return difference >= 0 && difference <= 3;
  }

  String _formatMembershipStatus(String? status) {
    if (status == null || status.trim().isEmpty) return 'Free Pee';
    if (status.toLowerCase() == 'free_peer') return 'Free Peer';

    return status
        .split('_')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final hasDates =
        profile.membershipStartsAt != null || profile.membershipEndsAt != null;
    final showRenewButton = profile.isOwnProfile &&
        (isExpired || isFree || isNearExpiry) &&
        onRenewPressed != null;

    bool isUpgrade = true;
    if (profile.membershipStartsAt != null &&
        profile.membershipEndsAt != null) {
      final difference = profile.membershipEndsAt!
          .difference(profile.membershipStartsAt!)
          .inDays;
      if (difference > 3) {
        isUpgrade = false;
      }
    } else if (profile.membershipStatus?.toLowerCase() == 'expired') {
      isUpgrade = false;
    }

    final buttonLabel = isUpgrade ? 'Upgrade' : 'Renew';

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
                color: isExpired ? Colors.red.shade700 : AppColor.primary,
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
                        text: _formatMembershipStatus(profile.membershipStatus),
                        style: TextStyle(
                          color: isExpired
                              ? Colors.red.shade600
                              : AppColor.textHeading,
                          fontWeight: FontWeight.w700,
                          fontSize: scaleFor(14),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (showRenewButton) ...[
                SizedBox(width: scaleFor(12)),
                // PrimaryPillButton(
                //   onPressed: onRenewPressed,

                //   label: buttonLabel,
                // ),
                PrimaryPillButton(
                  label: buttonLabel.toUpperCase(),
                  elevation: 0,
                  onPressed: onRenewPressed,
                  borderRadius: 20.0,
                  height: 28.0,
                  minWidth: 80.0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  textStyle: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                  // isAnimated: true,
                ),
              ],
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
    final dateColor = (isExpiry && isExpired)
        ? Colors.red.shade700
        : (isExpiry ? Colors.orange.shade800 : AppColor.textHeading);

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
            color: dateColor,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
