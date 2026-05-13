import 'package:flutter/material.dart';
import 'package:unity/features/highlights/domain/entities/highlight_definition.dart';
import 'package:unity/features/highlights/presentation/widgets/highlight_grid_card.dart';
import 'package:unity/screen/chat_list_screen.dart';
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
import 'package:unity/features/impact/presentation/screens/gratitude_script_screen.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/requirements/presentation/screens/incompleted_requirements_screen.dart';

class HighlightsScreen extends StatefulWidget {
  final bool isNestedTab;
  const HighlightsScreen({super.key, this.isNestedTab = false});

  @override
  State<HighlightsScreen> createState() => _HighlightsScreenState();
}

class _HighlightsScreenState extends State<HighlightsScreen> {
  Future<bool> _onWillPop() async {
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

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
        if (!didPop) {
          await _onWillPop();
        }
      },
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFFDDE4FF), // More pronounced light indigo
              Color(0xFFFFF1F1), // More pronounced light rose
            ],
          ),
        ),
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: SharedAppBar(
            titleText: 'Highlights',
            canShowBack: false,
            isTransparent: true,
            useRoundedCorners: false,
          ),
          body: _buildBody(scaleFor),
        ),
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
              _buildModalOption(
                icon: Icons.edit_note_rounded,
                title: 'Fill new form',
                subtitle: 'Recommend a friend or connection to Peers Global',
                color: AppColor.primary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RecommendPeerFormScreen(),
                    ),
                  );
                },
              ),
              SizedBox(height: scaleFor(12)),
              _buildModalOption(
                icon: Icons.history_rounded,
                title: 'Past recommendations',
                subtitle: 'View history of your recommendations',
                color: AppColor.textSecondary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const RecommendPeerHistoryScreen(),
                    ),
                  );
                },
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
              _buildModalOption(
                icon: Icons.edit_note_rounded,
                title: 'Fill new form',
                subtitle: 'Submit a new leadership interest',
                color: AppColor.primary,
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
              ),
              SizedBox(height: scaleFor(12)),
              _buildModalOption(
                icon: Icons.history_rounded,
                title: 'Past submissions',
                subtitle: 'View history of your submissions',
                color: AppColor.textSecondary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const LeadershipFormHistoryScreen(),
                    ),
                  );
                },
              ),
              SizedBox(height: scaleFor(16)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModalOption({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(12)),
        child: Container(
          padding: EdgeInsets.all(scaleFor(16)),
          decoration: BoxDecoration(
            color: color == AppColor.primary
                ? AppColor.primaryUltraLight
                : AppColor.backgroundLight,
            borderRadius: BorderRadius.circular(scaleFor(12)),
            border: Border.all(
              color: color == AppColor.primary
                  ? AppColor.primary.withValues(alpha: 0.2)
                  : AppColor.borderLight,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(scaleFor(10)),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(scaleFor(10)),
                ),
                child: Icon(icon, color: color, size: scaleFor(24)),
              ),
              SizedBox(width: scaleFor(16)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.withColor(
                        AppColor.textHeading,
                      ),
                    ),
                    SizedBox(height: scaleFor(2)),
                    Text(
                      subtitle,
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
    );
  }

  Widget _buildBody(double Function(double) scaleFor) {
    final highlightItems = <HighlightDefinition>[
      HighlightDefinition(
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
      HighlightDefinition(
        icon: Iconsax.heart,
        title: 'Gratitude Script',
        gradientColors: const [Color(0xFFF43F5E), Color(0xFFE11D48)],
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const GratitudeScriptScreen(),
            ),
          );
        },
      ),
      HighlightDefinition(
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
      HighlightDefinition(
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
      HighlightDefinition(
        icon: Icons.leaderboard_rounded,
        title: 'Leadership role',
        gradientColors: const [Color(0xFF6366F1), Color(0xFF8B5CF6)],
        onTap: _openLeadershipInterestOptions,
      ),
      HighlightDefinition(
        icon: Icons.person_add_rounded,
        title: 'Recommend a peer',
        gradientColors: const [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
        onTap: _openRecommendPeerOptions,
      ),
      HighlightDefinition(
        icon: Icons.school_rounded,
        title: 'Become a mentor',
        gradientColors: const [Color(0xFF7C3AED), Color(0xFFA855F7)],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/become-a-mentor/'),
      ),
      HighlightDefinition(
        icon: Icons.mic_rounded,
        title: 'Become a speaker',
        gradientColors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/become-a-speaker/'),
      ),
      HighlightDefinition(
        icon: Icons.handshake_rounded,
        title: 'Partner with us',
        gradientColors: const [Color(0xFF14B8A6), Color(0xFF0D9488)],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/partner-with-us/'),
      ),
      HighlightDefinition(
        icon: Icons.article_rounded,
        title: 'Share your SME story',
        gradientColors: const [Color(0xFFF59E0B), Color(0xFFD97706)],
        onTap: () => _launchExternalUrl(
          'https://docs.google.com/forms/d/e/1FAIpQLScK3L0G9tUslszQ-bu4WT_ITQ0ntbtQbeURHYV9704RH0ux9A/viewform',
        ),
      ),
      HighlightDefinition(
        icon: Icons.workspace_premium_rounded,
        title: 'Leadership certificate',
        gradientColors: const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
        onTap: () => _launchExternalUrl(
          'https://peersglobal.com/leadership-certification/',
        ),
      ),
      HighlightDefinition(
        icon: Icons.emoji_events_rounded,
        title: 'Entrepreneur certificate',
        gradientColors: const [Color(0xFFCA8A04), Color(0xFFEAB308)],
        onTap: () => _launchExternalUrl(
          'https://peersglobal.com/entrepreneur-certification/',
        ),
      ),
    ];

    final circleComingSoonItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Personal dashboard',
        gradientColors: const [Color(0xFF0EA5E9), Color(0xFF06B6D4)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Leaderboard',
        gradientColors: const [Color(0xFFEC4899), Color(0xFFF43F5E)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Relationship builder',
        gradientColors: const [Color(0xFF14B8A6), Color(0xFF0D9488)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Events & meetups',
        gradientColors: const [Color(0xFFF59E0B), Color(0xFFD97706)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Learning hub',
        gradientColors: const [Color(0xFF7C3AED), Color(0xFFEC4899)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
    ];

    final aiComingSoonItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Peers Global Genie',
        gradientColors: const [Color(0xFF2563EB), Color(0xFF7C3AED)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Collaboration Match AI - Genie',
        gradientColors: const [Color(0xFF0891B2), Color(0xFF2563EB)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Business Advisor AI - Genie',
        gradientColors: const [Color(0xFFCA8A04), Color(0xFFEA580C)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Follow-Up AI - Genie',
        gradientColors: const [Color(0xFFDB2777), Color(0xFF9333EA)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Global Expansion AI - Genie',
        gradientColors: const [Color(0xFF059669), Color(0xFF0D9488)],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        scaleFor(16),
        scaleFor(0), // No top padding
        scaleFor(16),
        scaleFor(0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHighlightsWrap(scaleFor, highlightItems),
          _buildUpcomingSection(
            scaleFor,
            circleComingSoonItems,
            aiComingSoonItems,
          ),
          SizedBox(height: scaleFor(100)),
        ],
      ),
    );
  }

  Widget _buildUpcomingSection(
    double Function(double) scaleFor,
    List<HighlightDefinition> circleItems,
    List<HighlightDefinition> aiItems,
  ) {
    return Padding(
      padding: EdgeInsets.only(top: scaleFor(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Icon(
                Icons.upcoming_rounded,
                size: scaleFor(26),
                color: AppColor.primary,
              ),
              SizedBox(width: scaleFor(12)),
              Text(
                'Upcoming',
                style: AppTypography.title.bold
                    .withColor(AppColor.textHeading)
                    .copyWith(fontSize: scaleFor(18)),
              ),
            ],
          ),
          SizedBox(height: scaleFor(12)),
          _buildUpcomingSubsectionLabel(scaleFor, 'Circle features'),
          _buildHighlightsWrap(scaleFor, circleItems, aspectRatio: 0.95),
          SizedBox(height: scaleFor(12)),
          _buildUpcomingSubsectionLabel(scaleFor, 'AI features'),
          _buildHighlightsWrap(scaleFor, aiItems, aspectRatio: 0.95),
        ],
      ),
    );
  }

  Widget _buildUpcomingSubsectionLabel(
    double Function(double) scaleFor,
    String title,
  ) {
    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(10)),
      child: Text(
        title,
        style: AppTypography.titleSmall.bold
            .withColor(AppColor.textHeading)
            .copyWith(fontSize: scaleFor(15)),
      ),
    );
  }

  Widget _buildHighlightsWrap(
    double Function(double) scaleFor,
    List<HighlightDefinition> items, {
    double aspectRatio = 1.05,
  }) {
    final screenWidth = MediaQuery.of(context).size.width;
    final itemWidth = (screenWidth - scaleFor(40)) / 3;
    final itemHeight = itemWidth / aspectRatio;

    // Chunk items into rows of 3
    final rows = <List<HighlightDefinition>>[];
    for (var i = 0; i < items.length; i += 3) {
      rows.add(items.sublist(i, i + 3 > items.length ? items.length : i + 3));
    }

    return Padding(
      padding: EdgeInsets.only(bottom: scaleFor(0)),
      child: Column(
        children: List.generate(rows.length, (rowIndex) {
          final rowItems = rows[rowIndex];
          final isLastRow = rowIndex == rows.length - 1;

          return Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: List.generate(rowItems.length, (itemIndex) {
              final item = rowItems[itemIndex];
              final isLastInRow = itemIndex == rowItems.length - 1;

              return SizedBox(
                width: itemWidth,
                height: itemHeight,
                child: HighlightGridCard(
                  scaleFor: scaleFor,
                  icon: item.icon,
                  title: item.title,
                  gradientColors: item.gradientColors,
                  onTap: item.onTap,
                  locked: item.locked,
                  showRightDivider: !isLastInRow,
                  showBottomDivider: !isLastRow,
                ),
              );
            }),
          );
        }),
      ),
    );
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
        ).showSnackBar(const SnackBar(content: Text('Could not open link')));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Could not open link')));
      }
    }
  }

  void _showComingSoonMessage() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("We're working on it with passion, coming soon"),
        duration: Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
