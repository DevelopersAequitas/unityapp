import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/features/collaborations/presentation/screens/find_build_collaborations_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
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
      final maxSheetHeight = screenHeight * 0.75;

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
        await AccessControlService.refreshFromServerIfPossible();
        if (AccessControlService.isFreePeer) {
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
          if (activity.refreshCoins) {
            try {
              context.read<CoinBloc>().add(const RefreshCoinsEvent());
            } catch (_) {}
          }
        });
      }

      final itemWidth = (screenWidth - scaleFor(32)) / 3;
      final itemHeight = itemWidth / 0.95;

      final activityGrid = Padding(
        padding: EdgeInsets.symmetric(horizontal: scaleFor(16)),
        child: Wrap(
          children: List.generate(_activities.length, (index) {
            final activity = _activities[index];
            final isLocked = isFree && !allowedTitles.contains(activity.title);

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
                  padding: const EdgeInsets.only(top: 12, bottom: 8),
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
                        'Collaboration Activities',
                        style: AppTypography.title.bold
                            .withColor(AppColor.textHeading)
                            .copyWith(fontSize: scaleFor(18)),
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
                    children: [activityGrid],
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

  const _ActivityDefinition({
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.screen,
    required this.refreshCoins,
    this.assetIconPath,
  });
}

const List<_ActivityDefinition> _activities = [
  _ActivityDefinition(
    icon: Icons.add_task_rounded,
    title: 'Add Impact',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: AddImpectScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.add_circle_outline,
    title: 'Collaborations',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: FindBuildCollaborationsScreen(),
    refreshCoins: false,
  ),
  _ActivityDefinition(
    icon: Icons.business_center_rounded,
    title: 'Business Deal',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: BusinessDealsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.people_alt_rounded,
    title: 'P2P Meeting',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: P2PMeetingsScreen(),
    refreshCoins: false,
  ),
  _ActivityDefinition(
    icon: Icons.description_rounded,
    title: 'Requirement',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: MyRequirementsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.swap_horiz_rounded,
    title: 'Referral',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ReferralsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.rate_review_rounded,
    title: 'Testimonial',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: TestimonialsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.circle,
    title: 'Claim Coin',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: ClaimYourCoinScreen(),
    refreshCoins: true,
    assetIconPath: 'assets/coin.png',
  ),
  _ActivityDefinition(
    icon: Icons.person_pin_circle_rounded,
    title: 'Visitor Register',
    gradientColors: [AppColor.primary, AppColor.primaryLight],
    screen: RegisterVisitorFormScreen(),
    refreshCoins: true,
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
    final effectiveColors = isLocked
        ? [
            AppColor.textTertiary.withValues(alpha: 0.15),
            AppColor.textTertiary.withValues(alpha: 0.25),
          ]
        : gradientColors;

    final effectiveIcon = isLocked ? Icons.lock_outline_rounded : icon;
    final titleColor = isLocked ? AppColor.textSecondary : AppColor.textHeading;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(14)),
        splashColor: effectiveColors[0].withValues(alpha: 0.1),
        highlightColor: effectiveColors[0].withValues(alpha: 0.05),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: scaleFor(52),
                height: scaleFor(52),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: effectiveColors,
                  ),
                  borderRadius: BorderRadius.circular(scaleFor(10)),
                  boxShadow: isLocked
                      ? null
                      : [
                          BoxShadow(
                            color: effectiveColors[0].withValues(alpha: 0.2),
                            blurRadius: scaleFor(10),
                            offset: const Offset(0, 4),
                          ),
                        ],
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
                    : Icon(
                        effectiveIcon,
                        color: Colors.white,
                        size: scaleFor(26),
                      ),
              ),
              SizedBox(height: scaleFor(8)),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0),
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: AppTypography.labelMedium.copyWith(
                    fontWeight: isLocked ? FontWeight.w400 : FontWeight.w600,
                    color: titleColor,
                    letterSpacing: -0.2,
                    fontSize: scaleFor(13),
                    height: 1.15,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
