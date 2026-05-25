import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/models/profile_model.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/shared_widgets/primary_pill_button.dart';

class HomeMembershipBanner extends StatefulWidget {
  final UserProfile profile;

  const HomeMembershipBanner({super.key, required this.profile});

  @override
  State<HomeMembershipBanner> createState() => _HomeMembershipBannerState();
}

class _HomeMembershipBannerState extends State<HomeMembershipBanner> {
  bool get isExpired {
    if (widget.profile.membershipStatus == 'expired') return true;
    if (widget.profile.membershipEndsAt != null &&
        widget.profile.membershipEndsAt!.isBefore(DateTime.now())) {
      return true;
    }
    return false;
  }

  bool get isFree {
    final status = widget.profile.membershipStatus;
    return status != 'member';
  }

  bool get isNewUser {
    return widget.profile.membershipStatus != 'expired';
  }

  void _onActionPressed(BuildContext context) {
    showSubscriptionBottomSheet(
      context,
      onPurchased: (planCode) async {
        if (context.mounted) {
          context.read<HomeBloc>().add(const FetchHomeStats());
        }
        await AccessControlService.refreshFromServerIfPossible();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Only show if the user is a free peer or expired
    if (!isFree && !isExpired) {
      return const SizedBox.shrink();
    }

    final double screenWidth = MediaQuery.of(context).size.width;

    // Theme values (Unified to primary color and white card styling)
    const Color accentColor = AppColor.primary;
    final String bannerTitle = 'The Magic Starts Here';
    final String bannerBadge = isNewUser ? 'UPGRADE' : 'RENEW';
    final String descriptionText = isNewUser
        ? 'Upgrade Now to unlock all premium features.'
        : 'Renew Now to unlock all premium features.';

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
                        colors: [
                          accentColor.withValues(alpha: 0.8),
                          accentColor,
                        ],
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
                                child: ShaderMask(
                                  shaderCallback: (bounds) => const LinearGradient(
                                    colors: [
                                      AppColor.primary,
                                      AppColor.primaryLight,
                                    ],
                                  ).createShader(bounds),
                                  child: Text(
                                    bannerTitle,
                                    style: AppTypography.title.copyWith(
                                      color: Colors.white, // Required for ShaderMask
                                      fontWeight: FontWeight.w900, // Premium ultra-bold banner typography
                                      fontSize: 16.5, // Perfect premium font size
                                      letterSpacing: 0.1,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              // Premium PrimaryPillButton with smooth shimmer
                              PrimaryPillButton(
                                label: bannerBadge,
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
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.6,
                                ),
                                isAnimated: true, // Eye-catching pulse & shimmer animation
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          // Subtitle Description in a beautifully highlighted soft capsule box
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12.0),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(
                                color: accentColor.withValues(alpha: 0.08),
                                width: 1.0,
                              ),
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [
                                  accentColor.withValues(alpha: 0.06),
                                  accentColor.withValues(alpha: 0.01),
                                ],
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(5),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: accentColor.withValues(alpha: 0.08),
                                        blurRadius: 4,
                                        offset: const Offset(0, 1),
                                      ),
                                    ],
                                  ),
                                  child: const Icon(
                                    Icons.stars_rounded,
                                    color: accentColor,
                                    size: 14,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    descriptionText,
                                    style: AppTypography.body.copyWith(
                                      color: AppColor.textPrimary, // Premium rich text
                                      fontSize: 13.0,
                                      fontWeight: FontWeight.w600,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                              ],
                            ),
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
