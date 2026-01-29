import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';

/// Simple placeholder screen for "Latest" menu from Home.
/// This keeps "Latest" separate from the timeline feed, similar
/// to how "Circulars" and "My Circles" have their own screens.
class LatestUpdatesScreen extends StatefulWidget {
  const LatestUpdatesScreen({super.key});

  @override
  State<LatestUpdatesScreen> createState() => _LatestUpdatesScreenState();
}

class _LatestUpdatesScreenState extends State<LatestUpdatesScreen> {
  int _currentIndex = 0;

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
          MaterialPageRoute(
            builder: (context) => const MyConnectionsScreen(
              showOnlyConnections: true,
              bottomNavIndex: 1, // Highlight My Peers tab
            ),
          ),
        );
        break;
      case 2:
        // Open unified activities bottom sheet from center (+) button
        showActivitiesBottomSheet(context);
        break;
      case 3:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MyActivityScreen()),
        );
        break;
      case 4:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ProfileScreen()),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeScreen = screenWidth >= 900;

    double scaleFor(double base) {
      if (isSmallPhone) return base * 0.85;
      if (isLargeScreen) return base * 1.2;
      if (isTablet) return base * 1.1;
      return base;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: Container(
            padding: EdgeInsets.all(scaleFor(8)),
            decoration: BoxDecoration(
              color: const Color(0xFFF0F2F5),
              borderRadius: BorderRadius.circular(scaleFor(12)),
            ),
            child: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: AppColor.textPrimary,
              size: scaleFor(16),
            ),
          ),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
        title: Text(
          'Latest',
          style: TextStyle(
            color: AppColor.textHeading,
            fontWeight: FontWeight.w700,
            fontSize: scaleFor(24),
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
      body: _buildBody(scaleFor),
      bottomNavigationBar: BottomNavBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
      ),
    );
  }

  void _openLeadershipInterestForm() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const LeadershipInterestFormScreen(),
      ),
    );
  }

  double scaleFor(double base) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmallPhone = screenWidth < 360;
    final isTablet = screenWidth >= 600 && screenWidth < 900;
    final isLargeScreen = screenWidth >= 900;
    if (isSmallPhone) return base * 0.85;
    if (isLargeScreen) return base * 1.2;
    if (isTablet) return base * 1.1;
    return base;
  }

  Widget _buildBody(double Function(double) scaleFor) {
    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(horizontal: scaleFor(20), vertical: scaleFor(16)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Latest',
            style: TextStyle(
              fontSize: scaleFor(16),
              fontWeight: FontWeight.w600,
              color: AppColor.textSecondary,
            ),
          ),
          SizedBox(height: scaleFor(12)),
          // Leadership Interest form card
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openLeadershipInterestForm,
              borderRadius: BorderRadius.circular(scaleFor(16)),
              child: Container(
                padding: EdgeInsets.all(scaleFor(16)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(scaleFor(16)),
                  border: Border.all(
                    color: Colors.grey.shade100.withOpacity(0.8),
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.04),
                      blurRadius: scaleFor(12),
                      offset: Offset(0, scaleFor(4)),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Container(
                      width: scaleFor(48),
                      height: scaleFor(48),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF6366F1),
                            Color(0xFF8B5CF6),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(scaleFor(12)),
                      ),
                      child: Icon(
                        Icons.leaderboard_rounded,
                        color: Colors.white,
                        size: scaleFor(24),
                      ),
                    ),
                    SizedBox(width: scaleFor(16)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Leadership Interest',
                            style: TextStyle(
                              fontSize: scaleFor(16),
                              fontWeight: FontWeight.w700,
                              color: AppColor.textHeading,
                            ),
                          ),
                          SizedBox(height: scaleFor(4)),
                          Text(
                            'Share your interest in leadership roles',
                            style: TextStyle(
                              fontSize: scaleFor(13),
                              color: AppColor.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      color: AppColor.textSecondary,
                      size: scaleFor(24),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SizedBox(height: scaleFor(24)),
          // Placeholder for more latest content
          Center(
            child: Column(
              children: [
                Icon(
                  Icons.timeline_outlined,
                  size: scaleFor(64),
                  color: AppColor.iconSecondary,
                ),
                SizedBox(height: scaleFor(16)),
                Text(
                  'More updates coming soon',
                  style: TextStyle(
                    fontSize: scaleFor(14),
                    color: AppColor.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

