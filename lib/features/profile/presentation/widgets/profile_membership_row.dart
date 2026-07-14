import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:intl/intl.dart';
import '../../domain/entities/profile_entity.dart';

class ProfileMembershipRow extends StatelessWidget {
  final ProfileEntity profile;
  final String? referralCode;
  final double Function(double) scaleFor;
  final VoidCallback? onRenewPressed;

  const ProfileMembershipRow({
    super.key,
    required this.profile,
    this.referralCode,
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
    if (status == null || status.trim().isEmpty) return 'Free Peer';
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
    final showRenewButton = profile.isOwnProfile && onRenewPressed != null;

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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section header with "Manage" link
        Row(
          children: [
            Text(
              'Subscription'.toUpperCase(),
              style: AppTypography.caption.copyWith(
                color: AppColor.textTertiary,
                letterSpacing: 1.2,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            if (showRenewButton)
              GestureDetector(
                onTap: onRenewPressed,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Manage',
                      style: TextStyle(
                        color: AppColor.primary,
                        fontSize: scaleFor(12),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Icon(
                      Icons.chevron_right,
                      size: scaleFor(16),
                      color: AppColor.primary,
                    ),
                  ],
                ),
              ),
          ],
        ),
        SizedBox(height: scaleFor(10)),
        // Card
        Container(
          padding: EdgeInsets.all(scaleFor(14)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scaleFor(14)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Column(
            children: [
              // Top row: icon + plan name + status badge
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(scaleFor(10)),
                    decoration: BoxDecoration(
                      color: isExpired
                          ? Colors.red.shade50
                          : AppColor.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.verified_user_outlined,
                      size: scaleFor(18),
                      color: isExpired ? Colors.red.shade600 : AppColor.primary,
                    ),
                  ),
                  SizedBox(width: scaleFor(12)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Plan',
                          style: TextStyle(
                            color: AppColor.textSecondary,
                            fontSize: scaleFor(10),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        SizedBox(height: scaleFor(1)),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _formatMembershipStatus(
                                  profile.membershipStatus,
                                ),
                                style: TextStyle(
                                  color: isExpired
                                      ? Colors.red.shade600
                                      : AppColor.textHeading,
                                  fontWeight: FontWeight.w600,
                                  fontSize: scaleFor(14),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: scaleFor(8)),
                            // Status badge
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: scaleFor(8),
                                vertical: scaleFor(2),
                              ),
                              decoration: BoxDecoration(
                                color: isExpired
                                    ? Colors.red.shade50
                                    : isFree
                                    ? Colors.grey.shade100
                                    : Colors.green.shade50,
                                borderRadius: BorderRadius.circular(
                                  scaleFor(12),
                                ),
                              ),
                              child: Text(
                                isExpired
                                    ? 'Expired'
                                    : isFree
                                    ? 'Free'
                                    : 'Active',
                                style: TextStyle(
                                  color: isExpired
                                      ? Colors.red.shade600
                                      : isFree
                                      ? Colors.grey.shade600
                                      : Colors.green.shade700,
                                  fontSize: scaleFor(10),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (showRenewButton)
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppColor.primary.withValues(alpha: 0.4),
                            blurRadius: 8,
                            spreadRadius: 1,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ElevatedButton(
                        onPressed: onRenewPressed,
                        style: ElevatedButton.styleFrom(
                          elevation: 0,
                          backgroundColor: AppColor.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: scaleFor(16),
                            vertical: scaleFor(8),
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: Text(
                          buttonLabel.toUpperCase(),
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: scaleFor(11),
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              if (hasDates) ...[
                SizedBox(height: scaleFor(14)),
                Divider(height: 1, color: AppColor.borderLight),
                SizedBox(height: scaleFor(14)),
                // 2-col date grid
                Row(
                  children: [
                    if (profile.membershipStartsAt != null)
                      Expanded(
                        child: _buildDateCell(
                          'Joined Since',
                          dateFormat.format(profile.membershipStartsAt!),
                          Icons.calendar_today_outlined,
                          isExpiry: false,
                        ),
                      ),
                    if (profile.membershipStartsAt != null &&
                        profile.membershipEndsAt != null)
                      Container(
                        height: scaleFor(32),
                        width: 1,
                        color: AppColor.borderLight,
                        margin: EdgeInsets.symmetric(horizontal: scaleFor(16)),
                      ),
                    if (profile.membershipEndsAt != null)
                      Expanded(
                        child: _buildDateCell(
                          'Valid Till',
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
        ),
      ],
    );
  }

  Widget _buildIconBtn(
    IconData icon,
    BuildContext context,
    VoidCallback onTap,
  ) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(8)),
        child: Container(
          padding: EdgeInsets.all(scaleFor(10)),
          decoration: BoxDecoration(
            color: AppColor.backgroundSecondary,
            borderRadius: BorderRadius.circular(scaleFor(8)),
            border: Border.all(color: AppColor.borderLight),
          ),
          child: Icon(icon, size: scaleFor(16), color: AppColor.primary),
        ),
      ),
    );
  }

  Widget _buildDateCell(
    String label,
    String date,
    IconData icon, {
    required bool isExpiry,
  }) {
    final dateColor = (isExpiry && isExpired)
        ? Colors.red.shade700
        : (isExpiry ? Colors.orange.shade800 : AppColor.textHeading);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: scaleFor(12), color: AppColor.textSecondary),
            SizedBox(width: scaleFor(5)),
            Text(
              label,
              style: TextStyle(
                fontSize: scaleFor(10),
                color: AppColor.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        SizedBox(height: scaleFor(3)),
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
