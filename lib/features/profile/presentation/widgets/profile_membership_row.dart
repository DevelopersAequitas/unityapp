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
    final showRenewButton =
        profile.isOwnProfile &&
        (isExpired || isFree || isNearExpiry) &&
        onRenewPressed != null;

    bool isUpgrade = true;
    if (profile.membershipStartsAt != null &&
        profile.membershipEndsAt != null) {
      final difference =
          profile.membershipEndsAt!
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
              'Membership'.toUpperCase(),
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
                        Text(
                          _formatMembershipStatus(profile.membershipStatus),
                          style: TextStyle(
                            color: isExpired
                                ? Colors.red.shade600
                                : AppColor.textHeading,
                            fontWeight: FontWeight.w600,
                            fontSize: scaleFor(14),
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Status badge
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: scaleFor(10),
                      vertical: scaleFor(4),
                    ),
                    decoration: BoxDecoration(
                      color: isExpired
                          ? Colors.red.shade50
                          : isFree
                          ? Colors.grey.shade100
                          : Colors.green.shade50,
                      borderRadius: BorderRadius.circular(scaleFor(20)),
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
                        fontSize: scaleFor(11),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (showRenewButton) ...[
                    SizedBox(width: scaleFor(8)),
                    PrimaryPillButton(
                      label: buttonLabel.toUpperCase(),
                      elevation: 0,
                      onPressed: onRenewPressed,
                      borderRadius: 20.0,
                      height: 28.0,
                      minWidth: 72.0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      textStyle: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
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
                          'Joined on',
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
                        margin: EdgeInsets.symmetric(
                          horizontal: scaleFor(16),
                        ),
                      ),
                    if (profile.membershipEndsAt != null)
                      Expanded(
                        child: _buildDateCell(
                          'Expires on',
                          dateFormat.format(profile.membershipEndsAt!),
                          Icons.event_busy_outlined,
                          isExpiry: true,
                        ),
                      ),
                  ],
                ),
                if (profile.isOwnProfile) ...[
                  SizedBox(height: scaleFor(14)),
                  Divider(height: 1, color: AppColor.borderLight),
                  SizedBox(height: scaleFor(14)),
                  Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(scaleFor(6)),
                        decoration: BoxDecoration(
                          color: AppColor.primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.share_outlined,
                          size: scaleFor(12),
                          color: AppColor.primary,
                        ),
                      ),
                      SizedBox(width: scaleFor(8)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Referral Code',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColor.textHeading,
                                fontWeight: FontWeight.w700,
                                fontSize: scaleFor(13),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: scaleFor(10)),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: scaleFor(12),
                            vertical: scaleFor(10),
                          ),
                          decoration: BoxDecoration(
                            color: AppColor.backgroundSecondary,
                            borderRadius: BorderRadius.circular(scaleFor(8)),
                            border: Border.all(color: AppColor.borderLight),
                          ),
                          child: referralCode == null
                              ? Row(
                                  children: [
                                    SizedBox(
                                      width: scaleFor(12),
                                      height: scaleFor(12),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColor.primary,
                                      ),
                                    ),
                                    SizedBox(width: scaleFor(8)),
                                    Text(
                                      'Fetching...',
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColor.textSecondary,
                                        fontSize: scaleFor(11),
                                      ),
                                    ),
                                  ],
                                )
                              : Row(
                                  children: [
                                    Icon(
                                      Icons.confirmation_number_outlined,
                                      size: scaleFor(13),
                                      color: AppColor.primary,
                                    ),
                                    SizedBox(width: scaleFor(6)),
                                    Text(
                                      referralCode!,
                                      style: AppTypography.titleSmall.copyWith(
                                        color: AppColor.textHeading,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.5,
                                        fontSize: scaleFor(12),
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      SizedBox(width: scaleFor(8)),
                      _buildIconBtn(
                        Icons.copy_outlined,
                        context,
                        () {
                          if (referralCode != null) {
                            Clipboard.setData(ClipboardData(text: referralCode!));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Referral code copied!')),
                            );
                          }
                        },
                      ),
                      SizedBox(width: scaleFor(8)),
                      _buildIconBtn(
                        Icons.share_outlined,
                        context,
                        () {
                          if (referralCode != null) {
                            SharePlus.instance.share(
                              ShareParams(
                                text:
                                    "Just joined Peers Global - A powerful community where entrepreneurs grow together through collaboration.\n\nIt's World's first AI-powered Community of Collaboration.\nJoin me inside. Use my personal invite link:\nhttps://peersunity.com/register?ref=$referralCode\nSee you there",
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ],
              ],
      ]),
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
          child: Icon(
            icon,
            size: scaleFor(16),
            color: AppColor.primary,
          ),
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
    final dateColor =
        (isExpiry && isExpired)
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
