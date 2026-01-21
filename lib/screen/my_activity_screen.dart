import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/bloc/coin/coin_state.dart';
import 'package:unity/widgets/coin_notification_dialog.dart';
import 'package:unity/services/coin_service.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/screen/p2p_meetings_screen.dart';
import 'package:unity/screen/requirements_screen.dart';
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/testimonials_screen.dart';
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/create_post_screen.dart';
import 'package:unity/screen/profile_screen.dart';

class MyActivityScreen extends StatefulWidget {
  const MyActivityScreen({super.key});

  @override
  State<MyActivityScreen> createState() => _MyActivityScreenState();
}

class _MyActivityScreenState extends State<MyActivityScreen> {
  int _currentIndex = 3;
  final CoinService _coinService = CoinService();

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });

    switch (index) {
      case 0:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const HomeScreen()),
        );
        break;
      case 1:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyConnectionsScreen()),
        );
        break;
      case 2:
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => const CreatePostScreen()),
        );
        break;
      case 3:
        // Already on My Activity
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
        break;
    }
  }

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
    final screenHeight = mediaQuery.size.height;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeScreen = screenWidth >= 900;
    final orientation = mediaQuery.orientation;
    
    double scale(double base) {
      if (isSmallPhone) return base * 0.85; // Smaller for small phones
      if (isLargeScreen) return base * 1.2;
      if (isTablet) return base * 1.1;
      return base;
    }

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        // Handle Android system back so it never closes the app directly
        if (!didPop && context.mounted) {
          // Go back to Home screen; Home already shows "Press Back Again To Exit"
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(builder: (context) => const HomeScreen()),
          );
        }
      },
      child: BlocListener<CoinBloc, CoinState>(
        listener: (context, state) async {
          // Show notification when coins increase
          if (state is CoinLoaded &&
              state.hasIncreased &&
              state.increaseAmount != null) {
            String message = 'Peers Global Coins';

            // Try to fetch coin history to get latest activity type
            try {
              final result = await _coinService.fetchCoinHistory();
              if (result['success'] == true && result['data'] != null) {
                final data = result['data'] as Map<String, dynamic>;
                final items = data['items'] as List<dynamic>? ?? [];
                if (items.isNotEmpty) {
                  final latestItem = items.first as Map<String, dynamic>;
                  final activityType =
                      latestItem['activity_type']?.toString().toLowerCase() ??
                          '';
                  final reasonLabel =
                      latestItem['reason_label']?.toString().toLowerCase() ??
                          '';
                  final activityTitle =
                      latestItem['activity_title']?.toString().toLowerCase() ??
                          '';
                  final combined = '$activityType $reasonLabel $activityTitle';

                  if (combined.contains('business') &&
                      combined.contains('deal')) {
                    message = 'Peers Global Coins for Business Deal';
                  } else if (combined.contains('p2p') ||
                      combined.contains('meeting')) {
                    message = 'Peers Global Coins for P2P Meeting';
                  } else if (combined.contains('referral')) {
                    message = 'Peers Global Coins for Referral Passed';
                  } else if (combined.contains('testimonial')) {
                    message = 'Peers Global Coins for Testimonial';
                  } else if (combined.contains('requirement')) {
                    message = 'Peers Global Coins for Requirement';
                  }
                }
              }
            } catch (_) {
              // Use default message if fetch fails
            }

            if (context.mounted) {
              CoinNotificationDialog.show(
                context,
                coinsEarned: state.increaseAmount!,
                message: message,
              );
            }
          }
        },
        child: Scaffold(
          backgroundColor: const Color(0xFFF8F9FA),
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: Container(
                padding: EdgeInsets.all(scale(8)),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0F2F5),
                  borderRadius: BorderRadius.circular(scale(12)),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  color: AppColor.textPrimary,
                  size: scale(16),
                ),
              ),
              onPressed: () {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => const HomeScreen()),
                );
              },
            ),
            title: Text(
              'My Activities',
              style: TextStyle(
                color: AppColor.textHeading,
                fontWeight: FontWeight.w700,
                fontSize: scale(24),
                letterSpacing: -0.8,
              ),
            ),
            centerTitle: false,
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(1),
              child: Container(
                height: 1,
                color: AppColor.divider.withOpacity(0.3),
              ),
            ),
          ),
          body: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // Activities Grid - Horizontally Centered
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  isSmallPhone ? scale(12) : scale(16),
                  isSmallPhone ? scale(16) : scale(20),
                  isSmallPhone ? scale(12) : scale(16),
                  scale(24) +
                      MediaQuery.of(context).padding.bottom +
                      80, // Bottom nav bar height + safe area
                ),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _getCrossAxisCount(context),
                    crossAxisSpacing: isSmallPhone ? scale(12) : scale(16),
                    mainAxisSpacing: isSmallPhone ? scale(12) : scale(16),
                    childAspectRatio: _getCardAspectRatio(context),
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      return TweenAnimationBuilder<double>(
                        tween: Tween(begin: 0.0, end: 1.0),
                        duration: Duration(milliseconds: 400 + (index * 60)),
                        curve: Curves.easeOutCubic,
                        builder: (context, value, child) {
                          return Transform.scale(
                            scale: 0.8 + (0.2 * value),
                            child: Opacity(opacity: value, child: child),
                          );
                        },
                        child: _buildEnhancedActivityCard(
                          context,
                          icon: _activities[index]['icon'],
                          title: _activities[index]['title'],
                          gradientColors: _activities[index]['gradientColors'],
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    _activities[index]['screen'],
                              ),
                            ).then((_) {
                              if (_activities[index]['refreshCoins'] == true) {
                                try {
                                  context
                                      .read<CoinBloc>()
                                      .add(const RefreshCoinsEvent());
                                } catch (_) {}
                              }
                            });
                          },
                        ),
                      );
                    },
                    childCount: _activities.length,
                  ),
                ),
              ),
            ],
          ),
          bottomNavigationBar: BottomNavBar(
            currentIndex: _currentIndex,
            onTap: _onTabTapped,
          ),
        ),
      ),
    );
  }

  final List<Map<String, dynamic>> _activities = [
    {
      'icon': Icons.business_center_rounded,
      'title': 'Business Deal',
      'gradientColors': [Color(0xFF6366F1), Color(0xFF8B5CF6)],
      'screen': BusinessDealsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.people_alt_rounded,
      'title': 'P2P Meeting',
      'gradientColors': [Color(0xFF06B6D4), Color(0xFF3B82F6)],
      'screen': P2PMeetingsScreen(),
      'refreshCoins': false,
    },
    {
      'icon': Icons.description_rounded,
      'title': 'Requirement',
      'gradientColors': [Color(0xFF10B981), Color(0xFF059669)],
      'screen': RequirementsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.swap_horiz_rounded,
      'title': 'Referral',
      'gradientColors': [Color(0xFFF59E0B), Color(0xFFEF4444)],
      'screen': ReferralsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.rate_review_rounded,
      'title': 'Testimonial',
      'gradientColors': [Color(0xFFEC4899), Color(0xFFBE185D)],
      'screen': TestimonialsScreen(),
      'refreshCoins': true,
    },
    {
      'icon': Icons.feedback_rounded,
      'title': 'Submit Feedback',
      'gradientColors': [Color(0xFF6366F1), Color(0xFF4F46E5)],
      'screen': AskFormScreen(),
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
        splashColor: gradientColors[0].withOpacity(0.2),
        highlightColor: gradientColors[0].withOpacity(0.1),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(scale(24)),
            border: Border.all(
              color: Colors.grey.shade100.withOpacity(0.5),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.06),
                blurRadius: scale(24),
                offset: Offset(0, scale(8)),
                spreadRadius: 0,
              ),
              BoxShadow(
                color: Colors.black.withOpacity(0.03),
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
                                    gradientColors[0].withOpacity(0.15),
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
                                    color: gradientColors[0].withOpacity(0.4),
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
                            color: gradientColors[0].withOpacity(0.08),
                            borderRadius: BorderRadius.circular(scale(6)),
                          ),
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: isSmallPhone ? scale(10) : scale(12),
                              fontWeight: FontWeight.w700,
                              color: AppColor.textHeading,
                              letterSpacing: -0.2,
                              height: 1.2,
                            ),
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
