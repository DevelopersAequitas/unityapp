import 'package:flutter/material.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/services/access_control_service.dart';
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

  DateTime? get _effectiveStartsAt =>
      profile.membershipStartsAt ??
      (profile.isOwnProfile ? AccessControlService.membershipStartsAt : null);

  DateTime? get _effectiveEndsAt =>
      profile.membershipEndsAt ??
      (profile.isOwnProfile ? AccessControlService.membershipEndsAt : null);

  bool get isExpired {
    if (profile.membershipStatus?.toLowerCase() == 'expired') return true;
    if (_effectiveEndsAt != null &&
        _effectiveEndsAt!.isBefore(DateTime.now())) {
      return true;
    }
    return false;
  }

  bool get isFree {
    if (_effectiveEndsAt != null &&
        _effectiveEndsAt!.isAfter(DateTime.now())) {
      return false;
    }
    final status = profile.membershipStatus?.toLowerCase();
    return status != 'member' && status != 'active';
  }

  bool get isNearExpiry {
    if (_effectiveEndsAt == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endsAt = DateTime(
      _effectiveEndsAt!.year,
      _effectiveEndsAt!.month,
      _effectiveEndsAt!.day,
    );
    final difference = endsAt.difference(today).inDays;
    return difference >= 0 && difference <= 3;
  }

  bool get isTrial {
    if (displayPlanName == 'Free Trial') return true;
    final status = (profile.membershipStatus ?? '').toLowerCase();
    final label = (profile.membershipStatusLabel ?? '').toLowerCase();
    final remainingDays = _effectiveEndsAt != null
        ? _effectiveEndsAt!.difference(DateTime.now()).inDays
        : 0;
    return (status.contains('trial') || label.contains('trial')) && remainingDays <= 7;
  }

  String get displayPlanName {
    // 1. Explicit plan name from profile entity
    if (profile.membershipPlanName != null &&
        profile.membershipPlanName!.trim().isNotEmpty &&
        !profile.membershipPlanName!.toLowerCase().contains('free_trial')) {
      return _formatPlanName(profile.membershipPlanName!.trim());
    }

    // 2. Check cached AccessControlService plan name if own profile
    if (profile.isOwnProfile &&
        AccessControlService.membershipPlanName != null &&
        AccessControlService.membershipPlanName!.trim().isNotEmpty &&
        !AccessControlService.membershipPlanName!.toLowerCase().contains('free_trial')) {
      return _formatPlanName(AccessControlService.membershipPlanName!.trim());
    }

    // 3. Resolve by slug or zoho code
    final slug = (profile.membershipPlanSlug ??
            (profile.isOwnProfile ? AccessControlService.zohoPlanCode : null))
        ?.toLowerCase()
        .trim();
    if (slug != null && slug.isNotEmpty && slug != 'null') {
      if (slug.contains('legacy') ||
          slug.contains('60m') ||
          slug.contains('60_month') ||
          slug.contains('60month')) {
        return AppEnvironment.product == Product.fampreneur ? 'Legacy Plan' : '5 Years Plan';
      }
      if (slug.contains('growth') ||
          slug.contains('24m') ||
          slug.contains('24_month') ||
          slug.contains('24month')) {
        return AppEnvironment.product == Product.fampreneur ? 'Growth Plan' : '2 Years Plan';
      }
      if (slug.contains('starter') ||
          slug.contains('12m') ||
          slug.contains('12_month') ||
          slug.contains('12month')) {
        return AppEnvironment.product == Product.fampreneur ? 'Starter Plan' : '1 Year Plan';
      }
    }

    // 4. Resolve by plan ID if numeric/known
    final planId = (profile.membershipPlanId ??
            (profile.isOwnProfile ? AccessControlService.membershipPlanId : null))
        ?.trim();
    if (planId != null && planId.isNotEmpty) {
      if (AppEnvironment.product == Product.fampreneur) {
        if (planId == '1') return 'Starter Plan';
        if (planId == '2') return 'Growth Plan';
        if (planId == '3') return 'Legacy Plan';
      }
    }

    // 5. Resolve by membership duration / expiry dates
    final startsAt = _effectiveStartsAt;
    final endsAt = _effectiveEndsAt;

    if (endsAt != null) {
      final now = DateTime.now();
      final remainingDays = endsAt.difference(now).inDays;
      final totalDays = startsAt != null ? endsAt.difference(startsAt).inDays : remainingDays;

      // Only match long-term plans if unexpired or recently expired (within 30 days)
      if (remainingDays > -30) {
        if (totalDays >= 1400 || remainingDays > 750) {
          return AppEnvironment.product == Product.fampreneur ? 'Legacy Plan' : '5 Years Plan';
        } else if (totalDays >= 500 || remainingDays > 380) {
          return AppEnvironment.product == Product.fampreneur ? 'Growth Plan' : '2 Years Plan';
        } else if (totalDays >= 60 || remainingDays > 35) {
          return AppEnvironment.product == Product.fampreneur ? 'Starter Plan' : '1 Year Plan';
        }
      }
    }

    // 6. Active or expired Free Trial
    final rawStatus = (profile.membershipStatus ?? '').toLowerCase().trim();
    final rawLabel = (profile.membershipStatusLabel ?? '').toLowerCase().trim();
    final isTrialUser = rawStatus.contains('trial') ||
        rawLabel.contains('trial') ||
        (profile.isOwnProfile && AccessControlService.isTrialActive);

    if (isTrialUser) {
      return 'Free Trial';
    }

    // 7. Fallback to status label or status
    if (profile.membershipStatusLabel != null &&
        profile.membershipStatusLabel!.trim().isNotEmpty) {
      final label = profile.membershipStatusLabel!.trim();
      if (label.toLowerCase() == 'free_trial_member' || label.toLowerCase() == 'trial member') {
        return 'Free Trial';
      }
      return label;
    }

    if (rawStatus.isEmpty || rawStatus == 'free_peer' || rawStatus == 'visitor') {
      return 'Free Peer';
    }
    if (rawStatus == 'free_trial_member' || rawStatus == 'free_trial') {
      return 'Free Trial';
    }
    if (rawStatus == 'member' || rawStatus == 'active') {
      return 'Active Member';
    }

    return rawStatus
        .split('_')
        .map((word) {
          if (word.isEmpty) return word;
          return word[0].toUpperCase() + word.substring(1).toLowerCase();
        })
        .join(' ');
  }

  String _formatPlanName(String name) {
    if (name.toLowerCase() == 'free_trial_member' ||
        name.toLowerCase() == 'free trial member' ||
        name.toLowerCase() == 'trial member') {
      return 'Free Trial';
    }
    return name;
  }

  String get displayMembershipStatus => displayPlanName;

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd, yyyy');
    final startsAt = _effectiveStartsAt;
    final endsAt = _effectiveEndsAt;
    final hasDates = startsAt != null || endsAt != null;
    final showRenewButton = profile.isOwnProfile && onRenewPressed != null;

    bool isUpgrade = true;
    if (endsAt != null) {
      final totalDays = startsAt != null ? endsAt.difference(startsAt).inDays : 0;
      final remainingDays = endsAt.difference(DateTime.now()).inDays;
      if (totalDays > 7 || remainingDays > 7) {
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
                                displayPlanName,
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
                                    : isTrial
                                    ? Colors.orange.shade50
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
                                    : isTrial
                                    ? 'Trial'
                                    : isFree
                                    ? 'Free'
                                    : 'Active',
                                style: TextStyle(
                                  color: isExpired
                                      ? Colors.red.shade600
                                      : isTrial
                                      ? Colors.orange.shade800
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
                    if (startsAt != null)
                      Expanded(
                        child: _buildDateCell(
                          'Joined Since',
                          dateFormat.format(startsAt),
                          Icons.calendar_today_outlined,
                          isExpiry: false,
                        ),
                      ),
                    if (startsAt != null && endsAt != null)
                      Container(
                        height: scaleFor(32),
                        width: 1,
                        color: AppColor.borderLight,
                        margin: EdgeInsets.symmetric(horizontal: scaleFor(16)),
                      ),
                    if (endsAt != null)
                      Expanded(
                        child: _buildDateCell(
                          'Valid Till',
                          dateFormat.format(endsAt),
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
