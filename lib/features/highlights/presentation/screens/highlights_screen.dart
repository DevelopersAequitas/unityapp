import 'package:flutter/material.dart';
import 'package:unity/features/collaborations/presentation/bloc/collaborations_event.dart';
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
import 'package:unity/features/collaborations/presentation/screens/incompleted_collaborations_screen.dart';
import 'package:unity/features/collaborations/presentation/widgets/latest_collaborations_widget.dart';
import 'package:unity/features/collaborations/presentation/bloc/collaborations_bloc.dart';
import 'package:unity/features/collaborations/data/datasources/collaborations_remote_data_source.dart';
import 'package:unity/features/collaborations/data/repositories_impl/collaborations_repository_impl.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_types_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_industries_tree_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/submit_collaboration_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_history_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/accept_collaboration_usecase.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/api_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';


class HighlightsScreen extends StatefulWidget {
  final bool isNestedTab;
  const HighlightsScreen({super.key, this.isNestedTab = false});

  @override
  State<HighlightsScreen> createState() => _HighlightsScreenState();
}

class _HighlightsScreenState extends State<HighlightsScreen> {
  late CollaborationsBloc _collaborationsBloc;

  @override
  void initState() {
    super.initState();
    final repository = CollaborationsRepositoryImpl(
      CollaborationsRemoteDataSource(ApiService()),
    );
    _collaborationsBloc = CollaborationsBloc(
      getIndustriesTree: GetIndustriesTreeUseCase(repository),
      getCollaborationTypes: GetCollaborationTypesUseCase(repository),
      submitCollaboration: SubmitCollaborationUseCase(repository),
      getCollaborationHistory: GetCollaborationHistoryUseCase(repository),
      acceptCollaboration: AcceptCollaborationUseCase(repository),
    );
    // Removed automatic fetch to comply with "manual reload instead of direct shows"
  }

  @override
  void dispose() {
    _collaborationsBloc.close();
    super.dispose();
  }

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
    final screenWidth = MediaQuery.sizeOf(context).width;
    return base * (screenWidth / 375).clamp(0.82, 1.25);
  }

  double _bottomScrollPadding() {
    final mediaQuery = MediaQuery.of(context);
    const bottomNavBarHeight = 64.0;
    return mediaQuery.padding.bottom + bottomNavBarHeight + scaleFor(20);
  }

  _HighlightGridLayout _gridLayoutFor(
    double availableWidth, {
    int maxTitleLines = 3,
  }) {
    final crossSpacing = scaleFor(6);
    final mainSpacing = scaleFor(8);
    final cellWidth = (availableWidth - (2 * crossSpacing)) / 3;
    final iconBoxSize = (cellWidth * 0.52).clamp(scaleFor(40), scaleFor(56));
    final titleFontSize = (cellWidth * 0.115).clamp(10.0, scaleFor(12));
    final verticalInset = scaleFor(4);
    final gap = scaleFor(6);
    final lineHeight = titleFontSize * 1.25;
    final cellHeight = (verticalInset * 2) +
        iconBoxSize +
        gap +
        (lineHeight * maxTitleLines) +
        scaleFor(4);

    return _HighlightGridLayout(
      cellWidth: cellWidth,
      cellHeight: cellHeight,
      crossSpacing: crossSpacing,
      mainSpacing: mainSpacing,
      maxTitleLines: maxTitleLines,
    );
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
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const MyNetworkScreen()),
          );
        },
      ),
      HighlightDefinition(
        icon: Iconsax.heart5,
        title: 'Gratitude Script',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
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
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) {
              showSubscriptionBottomSheet(context);
            }
            return;
          }
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const ChatListScreen(initialIndex: 1),
              ),
            );
          }
        },
      ),
      HighlightDefinition(
        icon: Icons.assignment_rounded,
        title: 'Open Requirement',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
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
        icon: Icons.link_rounded,
        title: 'Collaborations',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) {
              showSubscriptionBottomSheet(context);
            }
            return;
          }
          if (context.mounted) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const IncompletedCollaborationsScreen(),
              ),
            );
          }
        },
      ),
      HighlightDefinition(
        icon: Icons.leaderboard_rounded,
        title: 'Leadership role',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: _openLeadershipInterestOptions,
      ),
      HighlightDefinition(
        icon: Icons.person_add_rounded,
        title: 'Recommend a peer',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: _openRecommendPeerOptions,
      ),
      HighlightDefinition(
        icon: Icons.school_rounded,
        title: 'Become a mentor',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/become-a-mentor/'),
      ),
      HighlightDefinition(
        icon: Icons.mic_rounded,
        title: 'Become a speaker',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) {
              showSubscriptionBottomSheet(context);
            }
            return;
          }
          _launchExternalUrl('https://peersglobal.com/become-a-speaker/');
        },
      ),
      HighlightDefinition(
        icon: Icons.handshake_rounded,
        title: 'Partner with us',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/partner-with-us/'),
      ),
      HighlightDefinition(
        icon: Icons.article_rounded,
        title: 'Share your SME story',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _launchExternalUrl(
          'https://docs.google.com/forms/d/e/1FAIpQLScK3L0G9tUslszQ-bu4WT_ITQ0ntbtQbeURHYV9704RH0ux9A/viewform',
        ),
      ),
      HighlightDefinition(
        icon: Icons.workspace_premium_rounded,
        title: 'Leadership certificate',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) {
              showSubscriptionBottomSheet(context);
            }
            return;
          }
          _launchExternalUrl(
            'https://peersglobal.com/leadership-certification/',
          );
        },
      ),
      HighlightDefinition(
        icon: Icons.emoji_events_rounded,
        title: 'Entrepreneur certificate',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () async {
          await AccessControlService.refreshFromServerIfPossible();
          if (AccessControlService.isFreePeer) {
            if (context.mounted) {
              showSubscriptionBottomSheet(context);
            }
            return;
          }
          _launchExternalUrl(
            'https://peersglobal.com/entrepreneur-certification/',
          );
        },
      ),
    ];

    final circleComingSoonItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Personal dashboard',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Leaderboard',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Relationship builder',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Events & meetups',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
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
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Collaboration Match AI - Genie',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Business Advisor AI - Genie',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Follow-Up AI - Genie',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
      HighlightDefinition(
        icon: Icons.lock_rounded,
        title: 'Global Expansion AI - Genie',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        locked: true,
        onTap: _showComingSoonMessage,
      ),
    ];

    return RefreshIndicator(
      onRefresh: () async {
        _collaborationsBloc.add(const FetchCollaborationHistoryEvent());
        // Add other refreshes here if needed
      },
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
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
            const SizedBox(height: 24),
            BlocProvider.value(
              value: _collaborationsBloc,
              child: const LatestCollaborationsWidget(),
            ),
            _buildUpcomingSection(
              scaleFor,
              circleComingSoonItems,
              aiComingSoonItems,
            ),
            SizedBox(height: _bottomScrollPadding()),
          ],
        ),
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
          _buildHighlightsWrap(
            scaleFor,
            circleItems,
            maxTitleLines: 3,
          ),
          SizedBox(height: scaleFor(12)),
          _buildUpcomingSubsectionLabel(scaleFor, 'AI features'),
          _buildHighlightsWrap(
            scaleFor,
            aiItems,
            maxTitleLines: 4,
          ),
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
    int maxTitleLines = 3,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = _gridLayoutFor(
          constraints.maxWidth,
          maxTitleLines: maxTitleLines,
        );

        final rows = <List<HighlightDefinition>>[];
        for (var i = 0; i < items.length; i += 3) {
          rows.add(
            items.sublist(i, i + 3 > items.length ? items.length : i + 3),
          );
        }

        return Column(
          children: List.generate(rows.length, (rowIndex) {
            final rowItems = rows[rowIndex];
            final isLastRow = rowIndex == rows.length - 1;

            return Padding(
              padding: EdgeInsets.only(
                bottom: isLastRow ? 0 : layout.mainSpacing,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: List.generate(rowItems.length, (itemIndex) {
                  final item = rowItems[itemIndex];
                  final isLastInRow = itemIndex == rowItems.length - 1;

                  return Padding(
                    padding: EdgeInsets.only(
                      right: isLastInRow ? 0 : layout.crossSpacing,
                    ),
                    child: SizedBox(
                      width: layout.cellWidth,
                      height: layout.cellHeight,
                      child: HighlightGridCard(
                        scaleFor: scaleFor,
                        cellWidth: layout.cellWidth,
                        maxTitleLines: layout.maxTitleLines,
                        icon: item.icon,
                        title: item.title,
                        gradientColors: item.gradientColors,
                        onTap: item.onTap,
                        locked: item.locked,
                        showRightDivider: !isLastInRow,
                        showBottomDivider: !isLastRow,
                      ),
                    ),
                  );
                }),
              ),
            );
          }),
        );
      },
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

class _HighlightGridLayout {
  final double cellWidth;
  final double cellHeight;
  final double crossSpacing;
  final double mainSpacing;
  final int maxTitleLines;

  const _HighlightGridLayout({
    required this.cellWidth,
    required this.cellHeight,
    required this.crossSpacing,
    required this.mainSpacing,
    required this.maxTitleLines,
  });
}
