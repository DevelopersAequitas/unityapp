import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/p2p_meetings_screen.dart';
import 'package:unity/screen/requirements_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/testimonials_screen.dart';
import 'package:unity/screen/find_build_collaborations_screen.dart';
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

      final crossSpacing =
          (screenWidth * 0.018).clamp(5.0, 8.0);

      Future<void> onActivityTap(_ActivityDefinition activity) async {
        await AccessControlService.refreshFromServerIfPossible();
        if (AccessControlService.isFreePeer) {
          final allowedTitles = {
            'Referral',
            'Testimonial',
          };
          if (!allowedTitles.contains(activity.title)) {
            Navigator.of(sheetContext).pop();
            await showSubscriptionBottomSheet(context);
            return;
          }
        }

        Navigator.of(sheetContext).pop();

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => activity.screen,
          ),
        ).then((_) {
          if (activity.refreshCoins) {
            try {
              context.read<CoinBloc>().add(const RefreshCoinsEvent());
            } catch (_) {}
          }
        });
      }

      final activityGrid = Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        child: GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: crossSpacing,
            crossAxisSpacing: crossSpacing,
            childAspectRatio: 0.92,
          ),
          itemCount: _activities.length,
          itemBuilder: (context, index) {
            final activity = _activities[index];
            return _ActivityCard(
              icon: activity.icon,
              title: activity.title,
              gradientColors: activity.gradientColors,
              assetIconPath: activity.assetIconPath,
              onTap: () => onActivityTap(activity),
            );
          },
        ),
      );

      return ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        child: Material(
          color: Colors.white,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxSheetHeight),
            child: ListView(
              shrinkWrap: true,
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.only(bottom: bottomInset),
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Center(
                    child: Container(
                      width: 48,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.shade300,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Activities',
                        style: AppTypography.title.bold
                            .withColor(AppColor.textHeading),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.close,
                          color: AppColor.textPrimary,
                        ),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                activityGrid,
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
    title: 'Add Impect',
    gradientColors: [Color(0xFF0EA5E9), Color(0xFF22C55E)],
    screen: AddImpectScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.add_circle_outline,
    title: 'Find & Build Collaborations',
    gradientColors: [Color(0xFF2563EB), Color(0xFF7C3AED)],
    screen: FindBuildCollaborationsScreen(),
    refreshCoins: false,
  ),
  _ActivityDefinition(
    icon: Icons.business_center_rounded,
    title: 'Business Deal',
    gradientColors: [Color(0xFF6366F1), Color(0xFF8B5CF6)],
    screen: BusinessDealsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.people_alt_rounded,
    title: 'P2P Meeting',
    gradientColors: [Color(0xFF06B6D4), Color(0xFF3B82F6)],
    screen: P2PMeetingsScreen(),
    refreshCoins: false,
  ),
  _ActivityDefinition(
    icon: Icons.description_rounded,
    title: 'Requirement',
    gradientColors: [Color(0xFF10B981), Color(0xFF059669)],
    screen: RequirementsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.swap_horiz_rounded,
    title: 'Referral',
    gradientColors: [Color(0xFFF59E0B), Color(0xFFEF4444)],
    screen: ReferralsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.rate_review_rounded,
    title: 'Testimonial',
    gradientColors: [Color(0xFFEC4899), Color(0xFFBE185D)],
    screen: TestimonialsScreen(),
    refreshCoins: true,
  ),
  _ActivityDefinition(
    icon: Icons.circle, // fallback, asset will be used
    title: 'Claim Your Coin',
    gradientColors: [Color(0xFF10B981), Color(0xFF22C55E)],
    screen: ClaimYourCoinScreen(),
    refreshCoins: true,
    assetIconPath: 'assets/coin.png',
  ),
  _ActivityDefinition(
    icon: Icons.person_pin_circle_rounded,
    title: 'Register A Visitor',
    gradientColors: [Color(0xFF10B981), Color(0xFF059669)],
    screen: RegisterVisitorFormScreen(),
    refreshCoins: true,
  ),
];

class _ActivityCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final String? assetIconPath;

  const _ActivityCard({
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.onTap,
    this.assetIconPath,
  });

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    double scale(double base) => base * (width / 375).clamp(0.82, 1.02);

    final double iconContainerSize =
        assetIconPath != null ? scale(28) : scale(26);
    final double assetPadding = assetIconPath != null ? 0 : scale(3);
    final double iconSize = scale(22).clamp(20, 24);
    final double titleFontSize = scale(11).clamp(11, 12);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scale(11)),
        splashColor: gradientColors[0].withOpacity(0.15),
        highlightColor: gradientColors[0].withOpacity(0.08),
        child: Padding(
          padding: EdgeInsets.all(scale(1)),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(scale(11)),
              border: Border.all(
                color: Colors.grey.shade100.withOpacity(0.7),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: scale(8),
                  offset: Offset(0, scale(2)),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: scale(3),
                vertical: scale(4),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: iconContainerSize,
                    height: iconContainerSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradientColors,
                      ),
                      borderRadius: BorderRadius.circular(scale(8)),
                      boxShadow: [
                        BoxShadow(
                          color: gradientColors[0].withOpacity(0.16),
                          blurRadius: scale(7),
                          offset: Offset(0, scale(2)),
                        ),
                      ],
                    ),
                    child: assetIconPath != null
                        ? Padding(
                            padding: EdgeInsets.all(assetPadding),
                            child: Image.asset(
                              assetIconPath!,
                              fit: BoxFit.contain,
                            ),
                          )
                        : Icon(
                            icon,
                            color: Colors.white,
                            size: iconSize,
                          ),
                  ),
                  SizedBox(height: scale(6)),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w400,
                      color: AppColor.textHeading,
                      letterSpacing: -0.2,
                      fontSize: titleFontSize,
                      height: 1.12,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

