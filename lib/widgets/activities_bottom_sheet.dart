import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/collaborations/presentation/screens/find_build_collaborations_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';
import 'package:unity/screen/register_visitor_form_screen.dart';
import 'package:unity/screen/add_impect_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/coin_milestones_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaboration_history_screen.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';

/// Shows a bottom sheet with all key activities.
///
/// Intended to be opened from the center (+) button in the bottom navigation bar.
Future<void> showActivitiesBottomSheet(BuildContext context) async {
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) {
      final mediaQuery = MediaQuery.of(sheetContext);
      final screenHeight = mediaQuery.size.height;
      final screenWidth = mediaQuery.size.width;
      final bottomInset = mediaQuery.padding.bottom;
      final maxSheetHeight = screenHeight * 0.95;

      double scaleFor(double base) {
        final isSmallPhone = screenWidth < 360;
        final isTablet = screenWidth >= 600 && screenWidth < 900;
        final isLargeScreen = screenWidth >= 900;

        if (isSmallPhone) return base * 0.85;
        if (isLargeScreen) return base * 1.2;
        if (isTablet) return base * 1.1;
        return base;
      }

      final isFree = AccessControlService.isFreePeer;
      final allowedTitles = {'Referral', 'Testimonial'};

      Future<void> onActivityTap(_ActivityDefinition activity) async {
        if (activity.title == 'Gratitude Score') {
          Navigator.of(sheetContext).pop();
          AppSnackBar.show(
            context,
            message: 'Gratitude Score feature coming soon!',
          );
          return;
        }

        await AccessControlService.refreshFromServerIfPossible();
        if (!sheetContext.mounted || !context.mounted) return;
        if (AccessControlService.isFreePeer && activity.isLockable) {
          if (!allowedTitles.contains(activity.title)) {
            Navigator.of(sheetContext).pop();
            await showSubscriptionBottomSheet(context);
            return;
          }
        }

        Navigator.of(sheetContext).pop();

        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => activity.screen),
        ).then((_) {
          if (!context.mounted) return;
          if (activity.refreshCoins) {
            try {
              context.read<CoinBloc>().add(const RefreshCoinsEvent());
            } catch (_) {}
          }
        });
      }

      final itemWidth = (screenWidth - scaleFor(32)) / 4;
      final itemHeight = itemWidth * 1.32;

      final activityGrid = Padding(
        padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
        child: Wrap(
          runSpacing: scaleFor(8),
          children: List.generate(_activities.length, (index) {
            final activity = _activities[index];
            final isLocked =
                isFree &&
                activity.isLockable &&
                !allowedTitles.contains(activity.title);

            return SizedBox(
              width: itemWidth,
              height: itemHeight,
              child: _ActivityCard(
                scaleFor: scaleFor,
                icon: activity.icon,
                title: activity.title,
                gradientColors: activity.gradientColors,
                assetIconPath: activity.assetIconPath,
                isLocked: isLocked,
                onTap: () => onActivityTap(activity),
              ),
            );
          }),
        ),
      );

      final impactItemWidth = (screenWidth - scaleFor(32)) / 4;
      final impactItemHeight = impactItemWidth * 1.32;

      final impactGrid = Padding(
        padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
        child: Wrap(
          runSpacing: scaleFor(8),
          children: List.generate(_impactActivities.length, (index) {
            final activity = _impactActivities[index];
            final isLocked =
                isFree &&
                activity.isLockable &&
                !allowedTitles.contains(activity.title);

            return SizedBox(
              width: impactItemWidth,
              height: impactItemHeight,
              child: _ActivityCard(
                scaleFor: scaleFor,
                icon: activity.icon,
                title: activity.title,
                gradientColors: activity.gradientColors,
                assetIconPath: activity.assetIconPath,
                isLocked: isLocked,
                onTap: () => onActivityTap(activity),
              ),
            );
          }),
        ),
      );

      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Color(0xFFF8FAFC)],
            ),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Handle bar
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 8),
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                // Header
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: scaleFor(20),
                    vertical: scaleFor(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'CORE COLLABORATION ACTIONS',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: AppColor.textHeading,
                        ),
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        icon: Icon(
                          Icons.close_rounded,
                          color: AppColor.textTertiary,
                          size: scaleFor(22),
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    physics: const BouncingScrollPhysics(),
                    padding: EdgeInsets.only(bottom: bottomInset + 32),
                    children: [
                      activityGrid,
                      Padding(
                        padding: EdgeInsets.symmetric(vertical: scaleFor(8)),
                        child: Divider(
                          color: Colors.grey.shade200,
                          thickness: 1,
                          indent: scaleFor(16),
                          endIndent: scaleFor(16),
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: scaleFor(20),
                          vertical: scaleFor(8),
                        ),
                        child: Text(
                          'IMPACT DASHBOARD',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: AppColor.textHeading,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      impactGrid,
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}

class _ActivityDefinition {
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final Widget screen;
  final bool refreshCoins;
  final String? assetIconPath;
  final bool isLockable;

  const _ActivityDefinition({
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.screen,
    required this.refreshCoins,
    this.assetIconPath,
    this.isLockable = true,
  });
}

const List<_ActivityDefinition> _activities = [
  _ActivityDefinition(
    icon: Icons.calendar_month_outlined,
    title: 'Events',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: EventsScreen(),
    refreshCoins: false,
    isLockable: false,
  ),
  _ActivityDefinition(
    icon: Icons.person_add_outlined,
    title: 'Referral',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ReferralsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.business_center_outlined,
    title: 'Business Deal',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: BusinessDealsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.people_outline_rounded,
    title: 'P2P Meeting',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: P2PMeetingsScreen(),
    refreshCoins: false,
  ),
  _ActivityDefinition(
    icon: Icons.rate_review_outlined,
    title: 'Testimonial',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: TestimonialsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.campaign_outlined,
    title: 'Post an Ask',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: MyRequirementsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.handshake_outlined,
    title: 'Apply Collaboration',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: FindBuildCollaborationsScreen(),
    refreshCoins: false,
  ),
  _ActivityDefinition(
    icon: Icons.group_add_outlined,
    title: 'Collaboration Ask',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: AskFormScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.person_pin_circle_outlined,
    title: 'Register Visitor',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: RegisterVisitorFormScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.add_task_outlined,
    title: 'Add Impact',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: AddImpectScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.circle,
    title: 'Claim Coins',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ClaimYourCoinScreen(),
    refreshCoins: true,
    assetIconPath: 'assets/coin.png',
  ),
];

const List<_ActivityDefinition> _impactActivities = [
  _ActivityDefinition(
    icon: Icons.favorite_outline_rounded,
    title: 'My Impact Score',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: LifeImpactHistoryScreen(),
    refreshCoins: false,
    isLockable: false,
  ),
  _ActivityDefinition(
    icon: Icons.emoji_events_outlined,
    title: 'My Badges',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CoinMilestonesScreen(),
    refreshCoins: false,
    isLockable: false,
  ),
  _ActivityDefinition(
    icon: Icons.monetization_on_outlined,
    title: 'My Coins',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CoinsScreen(),
    refreshCoins: true,
    isLockable: false,
  ),
  _ActivityDefinition(
    icon: Icons.history_rounded,
    title: 'Collaboration History',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CollaborationHistoryScreen(),
    refreshCoins: false,
    isLockable: false,
  ),
  _ActivityDefinition(
    icon: Icons.share_location_outlined,
    title: 'My Referrals',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ReferralsScreen(),
    refreshCoins: true,
    isLockable: false,
  ),
  _ActivityDefinition(
    icon: Icons.volunteer_activism_outlined,
    title: 'Gratitude Score',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: TestimonialsScreen(),
    refreshCoins: true,
    isLockable: false,
  ),
];

class _ActivityCard extends StatelessWidget {
  final double Function(double) scaleFor;
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final String? assetIconPath;
  final bool isLocked;

  const _ActivityCard({
    required this.scaleFor,
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.onTap,
    required this.isLocked,
    this.assetIconPath,
  });

  @override
  Widget build(BuildContext context) {
    final containerColor = isLocked
        ? const Color(0xFFF1F3F5)
        : const Color(0xFFF4F7FB);

    final iconColor = isLocked ? AppColor.textTertiary : AppColor.primary;
    final effectiveIcon = isLocked ? Icons.lock_outline_rounded : icon;
    final titleColor = isLocked ? AppColor.textSecondary : AppColor.secondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(14)),
        splashColor: (isLocked ? AppColor.textTertiary : AppColor.primary)
            .withValues(alpha: 0.1),
        highlightColor: (isLocked ? AppColor.textTertiary : AppColor.primary)
            .withValues(alpha: 0.05),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: scaleFor(6)),
            Container(
              width: scaleFor(52),
              height: scaleFor(52),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: containerColor,
                borderRadius: BorderRadius.circular(scaleFor(14)),
              ),
              child: isLocked
                  ? Icon(
                      Icons.lock_outline_rounded,
                      color: AppColor.textTertiary,
                      size: scaleFor(24),
                    )
                  : assetIconPath != null
                  ? Padding(
                      padding: EdgeInsets.all(scaleFor(8)),
                      child: Image.asset(assetIconPath!, fit: BoxFit.contain),
                    )
                  : Icon(effectiveIcon, color: iconColor, size: scaleFor(24)),
            ),
            SizedBox(height: scaleFor(8)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: isLocked ? FontWeight.w400 : FontWeight.w500,
                  color: titleColor,
                  letterSpacing: -0.1,
                  fontSize: scaleFor(11.5),
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Simple bottom sheet widget used by EventPopupBottomSheet.
class ActivitiesBottomSheet extends StatelessWidget {
  final String title;
  final String description;
  final String? imageUrl;
  final String actionLabel;
  final VoidCallback onAction;

  const ActivitiesBottomSheet({
    Key? key,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.actionLabel,
    required this.onAction,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Drag handle
            Align(
              alignment: Alignment.center,
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              title,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(description),
            if (imageUrl != null) ...[
              const SizedBox(height: 12),
              Image.network(imageUrl!),
            ],
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton(
                onPressed: onAction,
                child: Text(actionLabel),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
