import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/features/collaborations/presentation/screens/collaborations_hub_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/core/constants/app_environment.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/services/settings_preferences_service.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/feedback/presentation/screens/feedback_screen.dart';
import 'package:unity/features/impact/presentation/screens/add_impact_screen.dart';
import 'package:unity/screen/register_visitor_form_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

class MyActivityScreen extends StatefulWidget {
  const MyActivityScreen({super.key});

  @override
  State<MyActivityScreen> createState() => _MyActivityScreenState();
}

class _MyActivityScreenState extends State<MyActivityScreen> {
  final CoinService _coinService = CoinService();

  int _getCrossAxisCount(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final orientation = mediaQuery.orientation;
    final isSmallPhone = width < 360;
    final isTablet = width >= 600 && width < 900;
    final isLargeTablet = width >= 900;

    if (orientation == Orientation.landscape) {
      // Landscape mode
      if (isLargeTablet) return 4;
      if (isTablet) return 3;
      return 3; // Phones in landscape
    } else {
      // Portrait mode
      if (isLargeTablet) return 3;
      if (isTablet) return 2;
      if (isSmallPhone) return 2; // Small phones
      return 2; // Regular phones
    }
  }

  double _getCardAspectRatio(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final width = mediaQuery.size.width;
    final orientation = mediaQuery.orientation;
    final isSmallPhone = width < 360;
    final isTablet = width >= 600 && width < 900;
    final isLargeTablet = width >= 900;

    if (orientation == Orientation.landscape) {
      // Landscape mode - wider cards
      if (isLargeTablet) return 0.85;
      if (isTablet) return 0.90;
      return 0.95; // Phones in landscape
    } else {
      // Portrait mode - smaller/shorter cards (higher value = shorter/wider)
      if (isLargeTablet) return 0.90;
      if (isTablet) return 1.0;
      if (isSmallPhone) return 1.05; // Small phones - shorter cards
      return 1.05; // Regular phones - shorter cards
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeScreen = screenWidth >= 900;

    double scale(double base) {
      if (isSmallPhone) return base * 0.85; // Smaller for small phones
      if (isLargeScreen) return base * 1.2;
      if (isTablet) return base * 1.1;
      return base;
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        // Handle Android system back so it never closes the app directly
        if (!didPop && context.mounted) {
          // Go back to MainLayoutScreen; Home already shows "Press Back Again To Exit"
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (context) => const MainLayoutScreen(initialIndex: 0),
            ),
            (route) => false,
          );
        }
      },
      child: BlocListener<CoinBloc, CoinState>(
        listener: (context, state) async {
          final isCurrent = ModalRoute.of(context)?.isCurrent ?? false;
          // Show notification when coins increase
          if (isCurrent &&
              state is CoinLoaded &&
              state.hasIncreased &&
              state.increaseAmount != null) {
            final String coinName = AppEnvironment.product == Product.fampreneur
                ? 'Fem Coins'
                : (AppEnvironment.product == Product.greenpreneur
                    ? 'Greenpreneur Coins'
                    : 'Peers Global Coins');
            String message = coinName;
            String? activityName;
            int? impactEarned;
            String? transactionId;
            DateTime? transactionTime;

            // Try to fetch coin history to get latest activity type
            try {
              final result = await _coinService.fetchCoinHistory();
              if (result['success'] == true && result['data'] != null) {
                final data = result['data'] as Map<String, dynamic>;
                final items = data['items'] as List<dynamic>? ?? [];
                if (items.isNotEmpty) {
                  final latestItem = items.first as Map<String, dynamic>;
                  transactionId = latestItem['id']?.toString();
                  final createdAtStr = latestItem['created_at']?.toString();
                  if (createdAtStr != null) {
                    transactionTime = DateTime.tryParse(createdAtStr)?.toLocal();
                  }

                  final activityType =
                      latestItem['activity_type']?.toString().toLowerCase() ??
                      '';
                  final reasonLabel =
                      latestItem['reason_label']?.toString().toLowerCase() ??
                      '';
                  final activityTitle =
                      latestItem['activity_title']?.toString().toLowerCase() ??
                      '';
                  final rawActivityTitle = latestItem['activity_title']?.toString();
                  final rawReasonLabel = latestItem['reason_label']?.toString();
                  
                  activityName = rawActivityTitle ?? rawReasonLabel;
                  if (activityName != null && activityName.toLowerCase().startsWith('activity:')) {
                    activityName = activityName.substring(9).trim();
                  }

                  final combined = '$activityType $reasonLabel $activityTitle';

                  if (combined.contains('business') ||
                      combined.contains('deal') ||
                      combined.contains('thank')) {
                    message = '$coinName for Business Deal';
                  } else if (combined.contains('p2p') ||
                      combined.contains('meeting')) {
                    message = '$coinName for P2P Meeting';
                  } else if (combined.contains('referral')) {
                    message = '$coinName for Referral Passed';
                  } else if (combined.contains('testimonial')) {
                    message = '$coinName for Testimonial';
                  } else if (combined.contains('requirement')) {
                    message = '$coinName for Requirement';
                  }

                  if (combined.contains('business') ||
                      combined.contains('deal') ||
                      combined.contains('thank') ||
                      combined.contains('testimonial')) {
                    impactEarned = 5;
                  } else if (combined.contains('p2p') ||
                      combined.contains('meeting') ||
                      combined.contains('referral')) {
                    impactEarned = 1;
                  }

                  if (latestItem['impact_delta'] != null && int.tryParse(latestItem['impact_delta'].toString()) != null && int.parse(latestItem['impact_delta'].toString()) > 0) {
                    impactEarned = int.tryParse(latestItem['impact_delta'].toString());
                  } else if (latestItem['impact'] != null && int.tryParse(latestItem['impact'].toString()) != null && int.parse(latestItem['impact'].toString()) > 0) {
                    impactEarned = int.tryParse(latestItem['impact'].toString());
                  }
                }
              }
            } catch (_) {
              // Use default message if fetch fails
            }

            // Suppress if the transaction occurred before the current app session started
            if (transactionTime != null && transactionTime.isBefore(CoinNotificationDialog.appStartTime.subtract(const Duration(minutes: 1)))) {
              return;
            }

            final isRequirement = message.toLowerCase().contains('requirement');
            final isTimeline = message.toLowerCase().contains('timeline');
            if (isRequirement &&
                !(await SettingsPreferencesService.getRequirementAlerts())) {
              return;
            }
            if (isTimeline &&
                !(await SettingsPreferencesService.getTimelineAlerts())) {
              return;
            }

            if (context.mounted) {
              CoinNotificationDialog.show(
                context,
                coinsEarned: state.increaseAmount!,
                message: message,
                activityName: activityName,
                impactEarned: impactEarned,
                transactionId: transactionId,
              );
            }
          }
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: SharedAppBar(
            backgroundColor: Colors.white,
            elevation: 0,

            title: Text('My Activities', style: AppTypography.headingLarge),
            centerTitle: false,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: AppColor.divider.withValues(alpha: 0.3),
              ),
            ),
          ),
          body: Column(
            children: [
              Expanded(
                child: GridView.builder(
                  padding: EdgeInsets.all(scale(16)),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _getCrossAxisCount(context),
                    crossAxisSpacing: scale(16),
                    mainAxisSpacing: scale(16),
                    childAspectRatio: _getCardAspectRatio(context),
                  ),
                  itemCount: _activities.length,
                  itemBuilder: (context, index) {
                    final activity = _activities[index];
                    return _buildEnhancedActivityCard(
                      context,
                      icon: activity['icon'],
                      title: activity['title'],
                      gradientColors: activity['gradientColors'],
                      onTap: () async {
                        final result = await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => activity['screen'],
                          ),
                        );

                        if (activity['refreshCoins'] == true &&
                            context.mounted &&
                            result == true) {
                          context.read<CoinBloc>().add(
                            const RefreshCoinsEvent(isSilent: true),
                          );
                        }
                      },
                    );
                  },
                ),
              ),
            ],
          ),
          // bottomNavigationBar: BottomNavBar(
          //   currentIndex: _currentIndex,
          //   onTap: _onTabTapped,
          // ),
        ),
      ),
    );
  }

  final List<Map<String, dynamic>> _activities = [
    {
      'icon': Icons.add_task_rounded,
      'title': 'Add Impact',
      'gradientColors': [Color(0xFF0EA5E9), Color(0xFF22C55E)],
      'screen': const AddImpactScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.add_circle_outline,
      'title': 'Collaborations',
      'gradientColors': [Color(0xFF2563EB), Color(0xFF7C3AED)],
      'screen': const CollaborationsHubScreen(initialTabIndex: 1),
      'refreshCoins': false,
    },
    {
      'icon': Icons.business_center_rounded,
      'title': 'Business Deal',
      'gradientColors': [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      'screen': const BusinessDealsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.people_alt_rounded,
      'title': 'P2P Meeting',
      'gradientColors': [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      'screen': const P2PMeetingsScreen(),
      'refreshCoins': false,
    },
    {
      'icon': Icons.description_rounded,
      'title': 'Requirement',
      'gradientColors': [Color(0xFF10B981), Color(0xFF059669)],
      'screen': const MyRequirementsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.swap_horiz_rounded,
      'title': 'Referral',
      'gradientColors': [Color(0xFFF59E0B), Color(0xFFEF4444)],
      'screen': const ReferralsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.rate_review_rounded,
      'title': 'Testimonial',
      'gradientColors': [Color(0xFFEC4899), Color(0xFFBE185D)],
      'screen': const TestimonialsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.feedback_rounded,
      'title': 'Submit Feedback',
      'gradientColors': [Color(0xFF6366F1), Color(0xFF4F46E5)],
      'screen': const FeedbackScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.person_pin_circle_rounded,
      'title': 'Register Visitor',
      'gradientColors': [Color(0xFF10B981), Color(0xFF059669)],
      'screen': const RegisterVisitorFormScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.circle,
      'title': 'Claim Your Coin',
      'gradientColors': [Color(0xFF10B981), Color(0xFF22C55E)],
      'screen': const ClaimYourCoinScreen(),
      'refreshCoins': true,
    },
  ];

  Widget _buildEnhancedActivityCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Color> gradientColors,
    required VoidCallback onTap,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeScreen = screenWidth >= 900;

    double scale(double base) {
      if (isSmallPhone) return base * 0.85; // Smaller for small phones
      if (isLargeScreen) return base * 1.2;
      if (isTablet) return base * 1.1;
      return base;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scale(24)),
        splashColor: gradientColors[0].withValues(alpha: 0.2),
        highlightColor: gradientColors[0].withValues(alpha: 0.1),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scale(24)),
            border: Border.all(
              color: Colors.grey.shade100.withValues(alpha: 0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: scale(24),
                offset: Offset(0, scale(8)),
                spreadRadius: 0,
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: scale(12),
                offset: Offset(0, scale(4)),
                spreadRadius: 0,
              ),
            ],
          ),
          child: Stack(
            children: [
              // Content - Horizontally and Vertically Centered
              Center(
                child: Padding(
                  padding: EdgeInsets.all(isSmallPhone ? scale(8) : scale(10)),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Enhanced Icon with multiple layers - Centered
                      Center(
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            // Outer glow - reduced size
                            Container(
                              width: isSmallPhone ? scale(38) : scale(44),
                              height: isSmallPhone ? scale(38) : scale(44),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    gradientColors[0].withValues(alpha: 0.15),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                            // Icon container with gradient
                            Container(
                              width: isSmallPhone ? scale(34) : scale(40),
                              height: isSmallPhone ? scale(34) : scale(40),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: gradientColors,
                                ),
                                borderRadius: BorderRadius.circular(scale(10)),
                                boxShadow: [
                                  BoxShadow(
                                    color: gradientColors[0].withValues(
                                      alpha: 0.4,
                                    ),
                                    blurRadius: scale(8),
                                    offset: Offset(0, scale(2)),
                                    spreadRadius: 0,
                                  ),
                                ],
                              ),
                              child: Icon(
                                icon,
                                color: Colors.white,
                                size: isSmallPhone ? scale(18) : scale(22),
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: isSmallPhone ? scale(5) : scale(6)),
                      // Title with enhanced styling - Centered
                      Center(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: scale(3),
                            vertical: scale(2),
                          ),
                          decoration: BoxDecoration(
                            color: gradientColors[0].withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(scale(6)),
                          ),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: AppTypography.caption.bold,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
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
