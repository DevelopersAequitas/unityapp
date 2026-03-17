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
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/find_build_collaborations_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';
import 'package:unity/screen/circle_join_requests_screen.dart';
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
      final sheetHeight = screenHeight * 0.7;

      return Container(
        height: sheetHeight,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Activities',
                    style: AppTypography.title.bold.withColor(AppColor.textHeading),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColor.textPrimary),
                    onPressed: () => Navigator.of(sheetContext).pop(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.15,
                  ),
                  itemCount: _activities.length,
                  itemBuilder: (context, index) {
                    final activity = _activities[index];
                    return _ActivityCard(
                      icon: activity.icon,
                      title: activity.title,
                      gradientColors: activity.gradientColors,
                      assetIconPath: activity.assetIconPath,
                      onTap: () async {
                        // Access control for free_peer users:
                        // They are allowed: Referral, Testimonial, Submit Feedback.
                        await AccessControlService.refreshFromServerIfPossible();
                        if (AccessControlService.isFreePeer) {
                          final allowedTitles = {
                            'Referral',
                            'Testimonial',
                            'Submit Feedback',
                          };
                          if (!allowedTitles.contains(activity.title)) {
                            Navigator.of(sheetContext).pop();
                            await showSubscriptionBottomSheet(context);
                            return;
                          }
                        }

                        // Close sheet first
                        Navigator.of(sheetContext).pop();

                        // Navigate to the selected activity screen
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => activity.screen,
                          ),
                        ).then((_) {
                          if (activity.refreshCoins) {
                            try {
                              context.read<CoinBloc>().add(const RefreshCoinsEvent());
                            } catch (_) {
                              // If CoinBloc is not available in this context, ignore.
                            }
                          }
                        });
                      },
                    );
                  },
                ),
              ),
            ),
          ],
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
    icon: Icons.feedback_rounded,
    title: 'Submit Feedback',
    gradientColors: [Color(0xFF6366F1), Color(0xFF4F46E5)],
    screen: AskFormScreen(),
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
    double scale(double base) => base * (width / 375).clamp(0.9, 1.2);

    // Slightly larger container for Peers Global coin; remove padding so coin fills box more.
    final double iconContainerSize =
        assetIconPath != null ? scale(52) : scale(40);
    final double assetPadding = assetIconPath != null ? 0 : scale(6);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scale(20)),
        splashColor: gradientColors[0].withOpacity(0.15),
        highlightColor: gradientColors[0].withOpacity(0.08),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scale(20)),
            border: Border.all(
              color: Colors.grey.shade100.withOpacity(0.7),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: scale(14),
                offset: Offset(0, scale(5)),
              ),
            ],
          ),
          child: Center(
            child: Padding(
              padding: EdgeInsets.all(scale(10)),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  // Icon
                  Container(
                    width: iconContainerSize,
                    height: iconContainerSize,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: gradientColors,
                      ),
                      borderRadius: BorderRadius.circular(scale(12)),
                      boxShadow: [
                        BoxShadow(
                          color: gradientColors[0].withOpacity(0.35),
                          blurRadius: scale(10),
                          offset: Offset(0, scale(3)),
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
                            size: scale(22),
                          ),
                  ),
                  SizedBox(height: scale(8)),
                  // Title
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTypography.labelMedium.bold.copyWith(
                      color: AppColor.textHeading,
                      letterSpacing: -0.2,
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

