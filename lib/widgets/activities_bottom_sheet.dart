import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/features/collaborations/presentation/screens/collaborations_hub_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/features/peers/presentation/screens/birthday_anniversary_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';
import 'package:unity/screen/register_visitor_form_screen.dart';
import 'package:unity/features/impact/presentation/screens/add_impact_screen.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/coin_milestones_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/features/vyapaar_jagat/presentation/screens/vyapaar_jagat_story_screen.dart';
import 'package:unity/features/introduced_peers/presentation/screens/introduced_peers_screen.dart';
// consolidated to CollaborationsHubScreen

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
      final allowedTitles = <String>{};

      Future<void> onActivityTap(_ActivityDefinition activity) async {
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
              context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
            } catch (_) {}
          }
        });
      }

      final activeActivities = _activities.where((activity) {
        if (activity.featureKey == null) return true;
        return AppConfigService.instance.isFeatureEnabled(activity.featureKey!);
      }).toList();

      final activeImpactActivities = _impactActivities.where((activity) {
        if (activity.featureKey == null) return true;
        return AppConfigService.instance.isFeatureEnabled(activity.featureKey!);
      }).toList();

      final itemWidth = (screenWidth - scaleFor(32)) / 4;
      final itemHeight = itemWidth * 1.32;

      final activityGrid = Padding(
        padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
        child: Wrap(
          runSpacing: scaleFor(8),
          children: List.generate(activeActivities.length, (index) {
            final activity = activeActivities[index];
            final isLocked =
                isFree &&
                activity.isLockable &&
                !allowedTitles.contains(activity.title);

            final activityTitle = AppConfigService.instance.translate(
              activity.featureKey ?? activity.title.toLowerCase().replaceAll(' ', '_'),
              activity.title,
            );
            return SizedBox(
              width: itemWidth,
              height: itemHeight,
              child: _ActivityCard(
                scaleFor: scaleFor,
                icon: activity.icon,
                title: activityTitle,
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
          children: List.generate(activeImpactActivities.length, (index) {
            final activity = activeImpactActivities[index];
            final isLocked =
                isFree &&
                activity.isLockable &&
                !allowedTitles.contains(activity.title);

            final activityTitle = AppConfigService.instance.translate(
              activity.featureKey ?? activity.title.toLowerCase().replaceAll(' ', '_'),
              activity.title,
            );
            return SizedBox(
              width: impactItemWidth,
              height: impactItemHeight,
              child: _ActivityCard(
                scaleFor: scaleFor,
                icon: activity.icon,
                title: activityTitle,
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
                        AppConfigService.instance.translate(
                          'actions_section_title',
                          'CORE COLLABORATION ACTIONS',
                        ),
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
                      if (activeActivities.isNotEmpty) activityGrid,
                      if (activeActivities.isNotEmpty &&
                          activeImpactActivities.isNotEmpty)
                        Padding(
                          padding: EdgeInsets.symmetric(vertical: scaleFor(8)),
                          child: Divider(
                            color: Colors.grey.shade200,
                            thickness: 1,
                            indent: scaleFor(16),
                            endIndent: scaleFor(16),
                          ),
                        ),
                      if (activeImpactActivities.isNotEmpty) ...[
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: scaleFor(20),
                            vertical: scaleFor(8),
                          ),
                          child: Text(
                            AppConfigService.instance.translate(
                              'impact_section_title',
                              'IMPACT DASHBOARD',
                            ),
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
                      SizedBox(height: bottomInset + 16),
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
  final String? featureKey;

  const _ActivityDefinition({
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.screen,
    required this.refreshCoins,
    this.assetIconPath,
    this.isLockable = true,
    this.featureKey,
  });
}

List<_ActivityDefinition> _activities = [
  _ActivityDefinition(
    icon: Iconsax.calendar_2,
    title: 'Events',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: EventsScreen(),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'events',
  ),
  _ActivityDefinition(
    icon: Iconsax.cake,
    title: 'Birthday & Anniversary',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: const BirthdayAnniversaryScreen(),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'birthday_anniversary',
  ),
  _ActivityDefinition(
    icon: Iconsax.user_tick,
    title: 'Referral',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ReferralsScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'referrals',
  ),
  _ActivityDefinition(
    icon: Iconsax.briefcase,
    title: 'Business Deal',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: BusinessDealsScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'business_deals',
  ),
  _ActivityDefinition(
    icon: Iconsax.profile_2user,
    title: 'P2P Meeting',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: P2PMeetingsScreen(),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'p2p_meetings',
  ),
  _ActivityDefinition(
    icon: Iconsax.like_dislike,
    title: 'Testimonial',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: TestimonialsScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'testimonials',
  ),
  _ActivityDefinition(
    icon: Iconsax.message_add,
    title: 'Post an Ask',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: MyRequirementsScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'requirements',
  ),
  _ActivityDefinition(
    icon: Iconsax.refresh,
    title: 'Apply Collaboration',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CollaborationsHubScreen(initialTabIndex: 1),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'collaborations',
  ),
  _ActivityDefinition(
    icon: Iconsax.message_question,
    title: 'Collaboration Ask',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: AskFormScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'collaboration_ask',
  ),
  _ActivityDefinition(
    icon: Iconsax.profile_add,
    title: 'Register Visitor',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: RegisterVisitorFormScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'visitor_registration',
  ),
  _ActivityDefinition(
    icon: Iconsax.activity,
    title: 'Add Impact',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: const AddImpactScreen(),
    refreshCoins: true,
    featureKey: 'add_impact',
  ),
  _ActivityDefinition(
    icon: Iconsax.coin,
    title: 'Claim Coins',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ClaimYourCoinScreen(),
    refreshCoins: true,
    assetIconPath: 'assets/coin.png',
    featureKey: 'claim_coins',
  ),
  _ActivityDefinition(
    icon: Iconsax.book_1,
    title: 'Vyapaar Jagat Story',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: VyapaarJagatStoryScreen(),
    refreshCoins: false,
    featureKey: 'sme_story',
  ),
  _ActivityDefinition(
    icon: Iconsax.crown,
    title: 'Top Community Builders',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: const IntroducedPeersScreen(),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'introduced_peers',
  ),
];

List<_ActivityDefinition> _impactActivities = [
  _ActivityDefinition(
    icon: Iconsax.status,
    title: 'My Impact Score',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: LifeImpactHistoryScreen(),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'impact_score',
  ),
  _ActivityDefinition(
    icon: Iconsax.medal,
    title: 'My Badges',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CoinMilestonesScreen(),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'badges',
  ),
  _ActivityDefinition(
    icon: Iconsax.empty_wallet,
    title: 'My Coins',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CoinsScreen(),
    refreshCoins: true,
    isLockable: false,
    featureKey: 'coins_wallet',
  ),
  _ActivityDefinition(
    icon: Iconsax.clock,
    title: 'Collaboration History',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: CollaborationsHubScreen(initialTabIndex: 2),
    refreshCoins: false,
    isLockable: false,
    featureKey: 'collaborations',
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
    final containerColor = assetIconPath != null
        ? Colors.transparent
        : const Color(0xFFF4F7FB);

    final iconColor = AppColor.primary;
    final titleColor = AppColor.secondary;

    final iconBoxSize = scaleFor(52);

    Widget iconBox = Container(
      width: iconBoxSize,
      height: iconBoxSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: containerColor,
        borderRadius: BorderRadius.circular(scaleFor(14)),
      ),
      child: assetIconPath != null
          ? OverflowBox(
              maxWidth: iconBoxSize * 1.3,
              maxHeight: iconBoxSize * 1.3,
              child: Image.asset(assetIconPath!, fit: BoxFit.contain),
            )
          : Icon(icon, color: iconColor, size: scaleFor(24)),
    );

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
            iconBox,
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
    super.key,
    required this.title,
    required this.description,
    this.imageUrl,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Container(
        color: Colors.white,
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          MediaQuery.of(context).padding.bottom + 16,
        ),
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
