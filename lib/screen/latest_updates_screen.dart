import 'package:flutter/material.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/features/leadership_form/presentation/screens/leadership_form_history_screen.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/screen/recommend_peer_history_screen.dart';
import 'package:unity/screen/my_network_screen.dart';
import 'package:unity/widgets/activities_bottom_sheet.dart';
import 'package:unity/screen/chat_list_screen.dart';
import 'package:unity/features/requirements/presentation/screens/incompleted_requirements_screen.dart';


/// Highlight hub (formerly Latest): leadership, recommend peer, visitors, etc.
/// Kept separate from the timeline feed, similar
/// to how "Circulars" and "My Circles" have their own screens.
class LatestUpdatesScreen extends StatefulWidget {
  final bool isNestedTab;
  const LatestUpdatesScreen({super.key, this.isNestedTab = false});

  @override
  State<LatestUpdatesScreen> createState() => _LatestUpdatesScreenState();
}

class _LatestUpdatesScreenState extends State<LatestUpdatesScreen> {
  int _currentIndex = 4;

  Future<bool> _onWillPop() async {
    // From the "Highlight" tab, always go back to the Home screen
    // instead of closing the app.
    if (context.mounted && !widget.isNestedTab) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => const MainLayoutScreen(initialIndex: 0),
        ),
        (route) => false,
      );
    }
    return false;
  }

  void _onTabTapped(int index) {
    if (index == 2) {
      showActivitiesBottomSheet(context);
      return;
    }

    setState(() {
      _currentIndex = index;
    });

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => MainLayoutScreen(initialIndex: index),
      ),
      (route) => false,
    );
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

    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          await _onWillPop();
        }
      },
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: SharedAppBar(title: Text('Highlight'), canShowBack: false),
        body: _buildBody(scaleFor),
        // bottomNavigationBar: widget.isNestedTab
        //     ? null
        //     : BottomNavBar(currentIndex: _currentIndex, onTap: _onTabTapped),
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
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(scaleFor(20)),
          ),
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
                style: AppTypography.title.bold.withColor(AppColor.textHeading),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past recommendations.',
                style: AppTypography.body.withColor(AppColor.textSecondary),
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
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.2),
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
                                style: AppTypography.titleSmall.withColor(
                                  AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'Recommend a friend or connection to Peers Global',
                                style: AppTypography.bodyMedium.withColor(
                                  AppColor.textSecondary,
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
              SizedBox(height: scaleFor(12)),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) =>
                            const RecommendPeerHistoryScreen(),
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
                            color: AppColor.textTertiary.withValues(
                              alpha: 0.15,
                            ),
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
                                style: AppTypography.titleSmall.withColor(
                                  AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'View history of your recommendations',
                                style: AppTypography.bodyMedium.withColor(
                                  AppColor.textSecondary,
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
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(scaleFor(20)),
          ),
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
                style: AppTypography.title.bold.withColor(AppColor.textHeading),
              ),
              SizedBox(height: scaleFor(8)),
              Text(
                'Fill a new form or view your past submissions.',
                style: AppTypography.body.withColor(AppColor.textSecondary),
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
                        builder: (context) =>
                            const LeadershipInterestFormScreen(),
                      ),
                    );
                  },
                  borderRadius: BorderRadius.circular(scaleFor(12)),
                  child: Container(
                    padding: EdgeInsets.all(scaleFor(16)),
                    decoration: BoxDecoration(
                      color: AppColor.primaryUltraLight,
                      borderRadius: BorderRadius.circular(scaleFor(12)),
                      border: Border.all(
                        color: AppColor.primary.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(scaleFor(10)),
                          decoration: BoxDecoration(
                            color: AppColor.primary.withValues(alpha: 0.2),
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
                                style: AppTypography.titleSmall.withColor(
                                  AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'Submit a new leadership interest',
                                style: AppTypography.bodyMedium.withColor(
                                  AppColor.textSecondary,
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
                        builder: (context) =>
                            const LeadershipFormHistoryScreen(),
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
                            color: AppColor.textTertiary.withValues(
                              alpha: 0.15,
                            ),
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
                                style: AppTypography.titleSmall.withColor(
                                  AppColor.textHeading,
                                ),
                              ),
                              SizedBox(height: scaleFor(2)),
                              Text(
                                'View history of your submissions',
                                style: AppTypography.bodyMedium.withColor(
                                  AppColor.textSecondary,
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

  Future<void> _launchExternalUrl(String url) async {
    try {
      var urlString = url.trim();
      if (!urlString.startsWith('http://') &&
          !urlString.startsWith('https://')) {
        urlString = 'https://$urlString';
      }
      final uri = Uri.parse(urlString);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open link')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Could not open link')));
      }
    }
  }

  void _showComingSoonMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text("We're working on it with passion, coming soon"),
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Widget _buildBody(double Function(double) scaleFor) {
    final highlightItems = <_HighlightDefinition>[
      _HighlightDefinition(
        icon: Icons.people_rounded,
        title: 'My Referrals',
        gradientColors: const [Color(0xFF6366F1), Color(0xFF4F46E5)],
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MyNetworkScreen()),
          );
        },
      ),
      _HighlightDefinition(
        icon: Icons.forum_rounded,
        title: 'Circle chat',
        gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const ChatListScreen(initialIndex: 1),
            ),
          );
        },
      ),
      _HighlightDefinition(
        icon: Icons.assignment_rounded,
        title: 'Requirement',
        gradientColors: const [Color(0xFF10B981), Color(0xFF059669)],
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const IncompletedRequirementsScreen(),
            ),
          );
        },
      ),
      _HighlightDefinition(
        icon: Icons.leaderboard_rounded,
        title: 'Leadership role',
        gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        onTap: _openLeadershipInterestOptions,
      ),
      _HighlightDefinition(
        icon: Icons.person_add_rounded,
        title: 'Recommend a peer',
        gradientColors: const [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
        onTap: _openRecommendPeerOptions,
      ),
      _HighlightDefinition(
        icon: Icons.school_rounded,
        title: 'Become a mentor',
        gradientColors: const [Color(0xFF7C3AED), Color(0xFFA855F7)],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/become-a-mentor/'),
      ),
      _HighlightDefinition(
        icon: Icons.mic_rounded,
        title: 'Become a speaker',
        gradientColors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/become-a-speaker/'),
      ),
      _HighlightDefinition(
        icon: Icons.handshake_rounded,
        title: 'Partner with us',
        gradientColors: const [Color(0xFF14B8A6), Color(0xFF0D9488)],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/partner-with-us/'),
      ),
      _HighlightDefinition(
        icon: Icons.article_rounded,
        title: 'Share your SME story',
        gradientColors: const [Color(0xFFF59E0B), Color(0xFFD97706)],
        onTap: () => _launchExternalUrl(
          'https://docs.google.com/forms/d/e/1FAIpQLScK3L0G9tUslszQ-bu4WT_ITQ0ntbtQbeURHYV9704RH0ux9A/viewform',
        ),
      ),
      _HighlightDefinition(
        icon: Icons.workspace_premium_rounded,
        title: 'Leadership certificate',
        gradientColors: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        onTap: () => _launchExternalUrl(
          'https://peersglobal.com/leadership-certification/',
        ),
      ),
      _HighlightDefinition(
        icon: Icons.emoji_events_rounded,
        title: 'Entrepreneur certificate',
        gradientColors: const [Color(0xFFCA8A04), Color(0xFFEAB308)],
        onTap: () => _launchExternalUrl(
          'https://peersglobal.com/entrepreneur-certification/',
        ),
      ),
      // _HighlightDefinition(
      //   icon: Icons.video_library_rounded,
      //   title: 'Tutorials',
      //   gradientColors: const [Color(0xFFEF4444), Color(0xFFDC2626)],
      //   onTap: () {
      //     Navigator.push(
      //       context,
      //       MaterialPageRoute(
      //         builder: (context) => const TutorialsScreen(),
      //       ),
      //     );
      //   },
      // ),
    ];

    final circleComingSoonItems = <_HighlightDefinition>[
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Personal dashboard',
        gradientColors: const [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Leaderboard',
        gradientColors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Relationship builder',
        gradientColors: const [Color(0xFF14B8A6), Color(0xFF0D9488)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Events & meetups',
        gradientColors: const [Color(0xFFF59E0B), Color(0xFFD97706)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Learning hub',
        gradientColors: const [Color(0xFF7C3AED), Color(0xFFEC4899)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
    ];

    final aiComingSoonItems = <_HighlightDefinition>[
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Peers Global Genie',
        gradientColors: const [Color(0xFF2563EB), Color(0xFF7C3AED)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Collaboration Match AI - Genie',
        gradientColors: const [Color(0xFF0891B2), Color(0xFF2563EB)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Business Advisor AI - Genie',
        gradientColors: const [Color(0xFFCA8A04), Color(0xFFEA580C)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Follow-Up AI - Genie',
        gradientColors: const [Color(0xFFDB2777), Color(0xFF9333EA)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      _HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Global Expansion AI - Genie',
        gradientColors: const [Color(0xFF059669), Color(0xFF0D9488)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.symmetric(
        horizontal: scaleFor(20),
        vertical: scaleFor(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (highlightItems.isNotEmpty)
            _buildHighlightsGrid(scaleFor, highlightItems),

          if (highlightItems.isEmpty)
            Center(
              child: Padding(
                padding: EdgeInsets.only(top: scaleFor(28)),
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
                      style: AppTypography.body.withColor(
                        AppColor.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          _buildUpcomingSection(
            scaleFor,
            circleComingSoonItems,
            aiComingSoonItems,
          ),
          SizedBox(height: scaleFor(24)),
        ],
      ),
    );
  }

  Widget _buildUpcomingSection(
    double Function(double) scaleFor,
    List<_HighlightDefinition> circleItems,
    List<_HighlightDefinition> aiItems,
  ) {
    return Padding(
      padding: EdgeInsets.only(top: scaleFor(22)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(scaleFor(14)),
          border: Border.all(color: AppColor.divider.withValues(alpha: 0.35)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: scaleFor(12),
              offset: Offset(0, scaleFor(4)),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          scaleFor(14),
          scaleFor(18),
          scaleFor(14),
          scaleFor(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: scaleFor(40),
                  height: scaleFor(40),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Color(0xFF7C3AED),
                        Color(0xFFEC4899),
                        Color(0xFFF59E0B),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(scaleFor(12)),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF7C3AED).withValues(alpha: 0.35),
                        blurRadius: scaleFor(10),
                        offset: Offset(0, scaleFor(3)),
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.upcoming_rounded,
                    size: scaleFor(22),
                    color: Colors.white,
                  ),
                ),
                SizedBox(width: scaleFor(12)),
                Text(
                  'Upcoming',
                  style: AppTypography.title.bold.withColor(
                    AppColor.textHeading,
                  ),
                ),
              ],
            ),
            SizedBox(height: scaleFor(16)),
            _buildUpcomingSubsectionLabel(scaleFor, 'Circle features'),
            _buildHighlightsGrid(scaleFor, circleItems, childAspectRatio: 0.78),
            SizedBox(height: scaleFor(8)),
            _buildUpcomingSubsectionLabel(scaleFor, 'AI features'),
            _buildHighlightsGrid(scaleFor, aiItems, childAspectRatio: 0.78),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingSubsectionLabel(
    double Function(double) scaleFor,
    String title,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(8)),
      child: Text(
        title,
        style: AppTypography.titleSmall.bold.withColor(AppColor.textHeading),
      ),
    );
  }

  Widget _buildHighlightsGrid(
    double Function(double) scaleFor,
    List<_HighlightDefinition> items, {
    double childAspectRatio = 0.88,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final crossSpacing = (screenWidth * 0.018).clamp(5.0, 8.0);

    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(12)),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: crossSpacing,
          crossAxisSpacing: crossSpacing,
          childAspectRatio: childAspectRatio,
        ),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final item = items[index];
          return _HighlightGridCard(
            scaleFor: scaleFor,
            icon: item.icon,
            title: item.title,
            gradientColors: item.gradientColors,
            onTap: item.onTap,
            locked: item.locked,
          );
        },
      ),
    );
  }
}

class _HighlightDefinition {
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool locked;

  const _HighlightDefinition({
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.onTap,
    this.locked = false,
  });
}

class _HighlightGridCard extends StatelessWidget {
  final double Function(double) scaleFor;
  final IconData icon;
  final String title;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool locked;

  const _HighlightGridCard({
    required this.scaleFor,
    required this.icon,
    required this.title,
    required this.gradientColors,
    required this.onTap,
    this.locked = false,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final width = screenWidth;
    double scale(double base) => base * (width / 375).clamp(0.82, 1.02);

    final double iconContainerSize = scale(26);
    final double iconSize = scale(22).clamp(20, 24);
    final double titleFontSize = scale(10.6).clamp(10.5, 12);

    final effectiveColors = gradientColors;
    final effectiveIcon = locked ? Icons.lock_rounded : icon;
    final titleColor = AppColor.textHeading;
    final maxTitleLines = locked ? 3 : 2;

    final radius = BorderRadius.circular(scaleFor(11));

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        splashColor: effectiveColors[0].withValues(alpha: 0.15),
        highlightColor: effectiveColors[0].withValues(alpha: 0.08),
        child: Padding(
          padding: EdgeInsets.all(scaleFor(1)),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: radius,
              border: Border.all(
                color: Colors.grey.shade100.withValues(alpha: 0.7),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: scaleFor(8),
                  offset: Offset(0, scaleFor(2)),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: scaleFor(3),
                vertical: scaleFor(4),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: iconContainerSize,
                    height: iconContainerSize,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: effectiveColors,
                      ),
                      borderRadius: BorderRadius.circular(scaleFor(8)),
                      boxShadow: [
                        BoxShadow(
                          color: effectiveColors[0].withValues(alpha: 0.16),
                          blurRadius: scaleFor(7),
                          offset: Offset(0, scaleFor(2)),
                        ),
                      ],
                    ),
                    child: Icon(
                      effectiveIcon,
                      color: Colors.white,
                      size: iconSize,
                    ),
                  ),
                  SizedBox(height: scaleFor(6)),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    softWrap: true,
                    style: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w400,
                      color: titleColor,
                      letterSpacing: -0.2,
                      fontSize: titleFontSize,
                      height: 1.12,
                    ),
                    maxLines: maxTitleLines,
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
