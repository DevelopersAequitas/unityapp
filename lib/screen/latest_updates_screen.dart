import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/widgets/bottom_nav_bar.dart';
import 'package:unity/screen/home_screen.dart';
import 'package:unity/screen/my_connections_screen.dart';
import 'package:unity/screen/my_activity_screen.dart';
import 'package:unity/screen/profile_screen.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/screen/leadership_form_history_screen.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/screen/recommend_peer_history_screen.dart';
import 'package:unity/screen/register_visitor_form_screen.dart';
import 'package:unity/screen/register_visitor_history_screen.dart';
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

  void _openRecommendPeerOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(scaleFor(20))),
        ),
        padding: EdgeInsets.all(scaleFor(20)),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Text(
                'Recommend A Peer',
                style: TextStyle(
                  fontSize: scaleFor(18),
                  fontWeight: FontWeight.w700,
                  color: AppColor.textHeading,
                ),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past recommendations.',
                style: TextStyle(
                  fontSize: scaleFor(14),
                  color: AppColor.textSecondary,
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RecommendPeerFormScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(scaleFor(10)),
                          ),
                          child: Icon(
                            Icons.edit_note_rounded,
                            color: AppColor.primary,
                            size: scaleFor(24),
                          ),
                        ),
                        SizedBox(width: scaleFor(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fill new form',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'Recommend a friend or connection to Peers Global',
                                style: TextStyle(
                                  fontSize: scaleFor(13),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppColor.textSecondary, size: scaleFor(24)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(12)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RecommendPeerHistoryScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.borderLight),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.textTertiary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(scaleFor(10)),
                          ),
                          child: Icon(
                            Icons.history_rounded,
                            color: AppColor.textSecondary,
                            size: scaleFor(24),
                          ),
                        ),
                        SizedBox(width: scaleFor(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'We keep your applications safe.',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'View history of your recommendations',
                                style: TextStyle(
                                  fontSize: scaleFor(13),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppColor.textSecondary, size: scaleFor(24)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  void _openRegisterVisitorOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(scaleFor(20))),
        ),
        padding: EdgeInsets.all(scaleFor(20)),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Text(
                'Register A Visitor',
                style: TextStyle(
                  fontSize: scaleFor(18),
                  fontWeight: FontWeight.w700,
                  color: AppColor.textHeading,
                ),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past registrations.',
                style: TextStyle(
                  fontSize: scaleFor(14),
                  color: AppColor.textSecondary,
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterVisitorFormScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(scaleFor(10)),
                          ),
                          child: Icon(
                            Icons.edit_note_rounded,
                            color: AppColor.primary,
                            size: scaleFor(24),
                          ),
                        ),
                        SizedBox(width: scaleFor(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fill new form',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'Register a visitor for an event',
                                style: TextStyle(
                                  fontSize: scaleFor(13),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppColor.textSecondary, size: scaleFor(24)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(12)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const RegisterVisitorHistoryScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.borderLight),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.textTertiary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(scaleFor(10)),
                          ),
                          child: Icon(
                            Icons.history_rounded,
                            color: AppColor.textSecondary,
                            size: scaleFor(24),
                          ),
                        ),
                        SizedBox(width: scaleFor(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'We keep your applications safe.',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'View history of your registrations',
                                style: TextStyle(
                                  fontSize: scaleFor(13),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppColor.textSecondary, size: scaleFor(24)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  void _openLeadershipInterestOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(scaleFor(20))),
        ),
        padding: EdgeInsets.all(scaleFor(20)),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColor.borderLight,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(20)),
              Text(
                'Leadership Interest',
                style: TextStyle(
                  fontSize: scaleFor(18),
                  fontWeight: FontWeight.w700,
                  color: AppColor.textHeading,
                ),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past submissions.',
                style: TextStyle(
                  fontSize: scaleFor(14),
                  color: AppColor.textSecondary,
                ),
              ),
              SizedBox(height: scaleFor(20)),
              // Fill new form
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LeadershipInterestFormScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.primary.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(scaleFor(10)),
                          ),
                          child: Icon(
                            Icons.edit_note_rounded,
                            color: AppColor.primary,
                            size: scaleFor(24),
                          ),
                        ),
                        SizedBox(width: scaleFor(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Fill new form',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'Submit a new leadership interest',
                                style: TextStyle(
                                  fontSize: scaleFor(13),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppColor.textSecondary, size: scaleFor(24)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(12)),
              // View past submissions
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const LeadershipFormHistoryScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.backgroundLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(color: AppColor.borderLight),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.textTertiary.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(scaleFor(10)),
                          ),
                          child: Icon(
                            Icons.history_rounded,
                            color: AppColor.textSecondary,
                            size: scaleFor(24),
                          ),
                        ),
                        SizedBox(width: scaleFor(16)),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'We keep your applications safe.',
                                style: TextStyle(
                                  fontSize: scaleFor(16),
                                  fontWeight: FontWeight.w600,
                                  color: AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'View history of your submissions',
                                style: TextStyle(
                                  fontSize: scaleFor(13),
                                  color: AppColor.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.chevron_right_rounded, color: AppColor.textSecondary, size: scaleFor(24)),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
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
              onTap: _openLeadershipInterestOptions,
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
          SizedBox(height: scaleFor(16)),
          // Recommend A Peer form card
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openRecommendPeerOptions,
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
                            Color(0xFF0EA5E9),
                            Color(0xFF06B6D4),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(scaleFor(12)),
                      ),
                      child: Icon(
                        Icons.person_add_rounded,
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
                            'Recommend A Peer',
                            style: TextStyle(
                              fontSize: scaleFor(16),
                              fontWeight: FontWeight.w700,
                              color: AppColor.textHeading,
                            ),
                          ),
                          SizedBox(height: scaleFor(4)),
                          Text(
                            'Refer a friend or connection to Peers Global',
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
          SizedBox(height: scaleFor(16)),
          // Register A Visitor form card
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _openRegisterVisitorOptions,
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
                            Color(0xFF10B981),
                            Color(0xFF059669),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(scaleFor(12)),
                      ),
                      child: Icon(
                        Icons.person_pin_circle_rounded,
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
                            'Register A Visitor',
                            style: TextStyle(
                              fontSize: scaleFor(16),
                              fontWeight: FontWeight.w700,
                              color: AppColor.textHeading,
                            ),
                          ),
                          SizedBox(height: scaleFor(4)),
                          Text(
                            'Register a visitor for a physical or online event',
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

