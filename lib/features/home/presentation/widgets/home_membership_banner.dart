import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/features/subscription/presentation/screens/subscription_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

import 'package:unity/services/app_config_service.dart';

class HomeMembershipBanner extends StatefulWidget {
  final UserProfile profile;

  const HomeMembershipBanner({super.key, required this.profile});

  @override
  State<HomeMembershipBanner> createState() => _HomeMembershipBannerState();
}

class _HomeMembershipBannerState extends State<HomeMembershipBanner> {
  bool get isExpired {
    if (widget.profile.membershipEndsAt != null &&
        widget.profile.membershipEndsAt!.isAfter(DateTime.now())) {
      return false;
    }
    if (widget.profile.membershipStatus?.toLowerCase() == 'expired') {
      return true;
    }
    if (widget.profile.membershipEndsAt != null &&
        widget.profile.membershipEndsAt!.isBefore(DateTime.now())) {
      return true;
    }
    return false;
  }

  bool get isFree {
    if (widget.profile.membershipEndsAt != null &&
        widget.profile.membershipEndsAt!.isAfter(DateTime.now())) {
      return false;
    }
    final status = widget.profile.membershipStatus?.toLowerCase();
    return status != 'member' && status != 'active';
  }

  bool get isNearExpiry {
    if (widget.profile.membershipEndsAt == null) return false;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final endsAt = DateTime(
      widget.profile.membershipEndsAt!.year,
      widget.profile.membershipEndsAt!.month,
      widget.profile.membershipEndsAt!.day,
    );
    final difference = endsAt.difference(today).inDays;
    return difference >= 0 && difference <= 3;
  }

  bool get isNewUser {
    return widget.profile.membershipStatus != 'expired';
  }

  void _onActionPressed(BuildContext context) {
    Navigator.of(context).push(
      SubscriptionScreen.route(
        onPurchased: (planCode) async {
          if (context.mounted) {
            context.read<HomeBloc>().add(const FetchHomeStats());
          }
          await AccessControlService.refreshFromServerIfPossible();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!AppConfigService.instance.isFeatureEnabled('subscriptions') ||
        !AppConfigService.instance.isFeatureEnabled('membership_banner')) {
      return const SizedBox.shrink();
    }

    // Only show if the user is in free trial, a free peer, expired, or near expiry
    if (!AccessControlService.isTrialActive && !isFree && !isExpired && !isNearExpiry) {
      return const SizedBox.shrink();
    }

    final double screenWidth = MediaQuery.of(context).size.width;

    // Theme values (Unified to primary color and white card styling)
    final Color accentColor = AppColor.primary;

    bool isUpgrade = true;
    if (widget.profile.membershipStartsAt != null &&
        widget.profile.membershipEndsAt != null) {
      final difference = widget.profile.membershipEndsAt!
          .difference(widget.profile.membershipStartsAt!)
          .inDays;
      if (difference > 3) {
        isUpgrade = false;
      }
    } else if (widget.profile.membershipStatus?.toLowerCase() == 'expired') {
      isUpgrade = false;
    }

    final bool isTrial = AccessControlService.isTrialActive;
    final int trialDays = AccessControlService.trialDaysRemaining;

    final String bannerBadge = isTrial
        ? 'FREE TRIAL'
        : (isUpgrade ? 'UPGRADE' : 'RENEW');
    final String descriptionText = isTrial
        ? 'Free trial active ($trialDays day${trialDays == 1 ? '' : 's'} remaining). Upgrade anytime for continuous access.'
        : (isUpgrade
            ? 'Upgrade Now to unlock all premium features.'
            : 'Renew Now to unlock all premium features.');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Container(
        width: screenWidth,
        decoration: BoxDecoration(
          color: Colors.white, // Pristine white card background
          borderRadius: BorderRadius.circular(16.0),
          border: Border.all(
            color: accentColor.withValues(
              alpha: 0.15,
            ), // Subtle primary accent border
            width: 1.0,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(
                alpha: 0.05,
              ), // Soft premium brand shadow
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Vertical primary brand accent bar on the left edge as a beautiful gradient
              Container(
                width: 4.5,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [accentColor.withValues(alpha: 0.8), accentColor],
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 14.0,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Row: Gradient-styled Title on left, Action button on right
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              descriptionText,
                              style: AppTypography.body.copyWith(
                                color:
                                    AppColor.textPrimary, // Premium rich text
                                fontSize: 13.0,
                                fontWeight: FontWeight.w600,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          // Premium PrimaryPillButton with smooth shimmer
                          PrimaryPillButton(
                            label: bannerBadge,
                            elevation: 0,
                            onPressed: () => _onActionPressed(context),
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
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
