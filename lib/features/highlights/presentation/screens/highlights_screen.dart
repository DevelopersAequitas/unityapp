import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:share_plus/share_plus.dart';
import 'package:unity/screen/chat_list_screen.dart';
import 'package:unity/screen/main_layout_screen.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:iconsax/iconsax.dart';

// Blocs & Core theme
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/profile/presentation/bloc/profile_event.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

// Services & Utils
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/services/api_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';

// Action screens
import 'package:unity/screen/referrals_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/find_build_collaborations_screen.dart';
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/register_visitor_form_screen.dart';
import 'package:unity/screen/add_impect_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';

// Impact dashboard screens
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/coin_milestones_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaboration_history_screen.dart';

// Menu screens
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/event_videos_screen.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/screen/invoice_list_screen.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/screen/settings_screen.dart';
import 'package:unity/features/feedback/presentation/screens/feedback_screen.dart';
import 'package:unity/features/support/presentation/screens/submit_ticket_screen.dart';

// Pre-existing Screen specific imports
import 'package:unity/features/collaborations/presentation/bloc/collaborations_event.dart';
import 'package:unity/features/highlights/domain/entities/highlight_definition.dart';
import 'package:unity/features/collaborations/presentation/widgets/latest_collaborations_widget.dart';
import 'package:unity/features/collaborations/presentation/bloc/collaborations_bloc.dart';
import 'package:unity/features/collaborations/data/datasources/collaborations_remote_data_source.dart';
import 'package:unity/features/collaborations/data/repositories_impl/collaborations_repository_impl.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_types_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_industries_tree_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/submit_collaboration_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/get_collaboration_history_usecase.dart';
import 'package:unity/features/collaborations/domain/usecases/accept_collaboration_usecase.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/features/leadership_form/presentation/screens/leadership_form_history_screen.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';
import 'package:unity/screen/recommend_peer_history_screen.dart';
import 'package:unity/screen/my_network_screen.dart';
import 'package:unity/features/impact/presentation/screens/gratitude_script_screen.dart';
import 'package:unity/features/requirements/presentation/screens/incompleted_requirements_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/incompleted_collaborations_screen.dart';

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

  Future<void> _onActionTap(
    Widget screen,
    String title, {
    bool isLockable = true,
  }) async {
    if (title == 'Gratitude Score') {
      AppSnackBar.show(
        context,
        message: 'Gratitude Score feature coming soon!',
      );
      return;
    }

    await AccessControlService.refreshFromServerIfPossible();
    if (AccessControlService.isFreePeer && isLockable) {
      final allowed = {'Referral', 'Testimonial'};
      if (!allowed.contains(title)) {
        showSubscriptionBottomSheet(context);
        return;
      }
    }

    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => screen),
      ).then((_) {
        try {
          context.read<CoinBloc>().add(const RefreshCoinsEvent());
        } catch (_) {}
      });
    }
  }

  Future<void> _rateApp() async {
    String url = '';
    if (Platform.isAndroid) {
      url =
          'https://play.google.com/store/apps/details?id=com.peers.peersunity';
    } else if (Platform.isIOS) {
      url = 'https://apps.apple.com/app/id1234567890';
    }

    if (url.isNotEmpty) {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  Future<void> _shareApp() async {
    const baseMessage =
        '''Hey,\nHow are you doing?\nI am Entrepreneur at Peers Global, a trusted entrepreneur community focused on growth, collaboration, and long-term relationships.\n\nI felt this platform could add value to your journey, so sharing this with you.\nJust explore and see if it resonates.''';
    String shareText = '$baseMessage\n\n';
    if (Platform.isAndroid) {
      shareText +=
          'https://play.google.com/store/apps/details?id=com.peers.peersunity';
    } else if (Platform.isIOS) {
      shareText +=
          'https://apps.apple.com/us/app/peers-global-unity/id6739198477';
    }
    await Share.share(shareText);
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

  Widget _buildSectionHeader(
    double Function(double) scaleFor,
    String title,
    IconData icon,
  ) {
    return Padding(
      padding: EdgeInsets.only(top: scaleFor(24), bottom: scaleFor(12)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: scaleFor(22), color: AppColor.primary),
              SizedBox(width: scaleFor(10)),
              Text(
                title,
                style: AppTypography.title.bold
                    .withColor(AppColor.textHeading)
                    .copyWith(fontSize: scaleFor(16)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(color: Colors.grey.shade200, thickness: 1),
        ],
      ),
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
        child: _buildBody(scaleFor),
      ),
    );
  }

  Widget _buildBody(double Function(double) scaleFor) {
    final highlightItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Icons.people_outline_rounded,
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
        icon: Icons.favorite_outline_rounded,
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
        icon: Icons.forum_outlined,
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
        icon: Icons.assignment_outlined,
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
        icon: Icons.link,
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
        icon: Icons.leaderboard_outlined,
        title: 'Leadership role',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: _openLeadershipInterestOptions,
      ),
      HighlightDefinition(
        icon: Icons.person_add_outlined,
        title: 'Recommend a peer',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: _openRecommendPeerOptions,
      ),
      HighlightDefinition(
        icon: Icons.school_outlined,
        title: 'Become a mentor',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/become-a-mentor/'),
      ),
      HighlightDefinition(
        icon: Icons.mic_outlined,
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
        icon: Icons.handshake_outlined,
        title: 'Partner with us',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _launchExternalUrl('https://peersglobal.com/partner-with-us/'),
      ),
      HighlightDefinition(
        icon: Icons.article_outlined,
        title: 'Share your SME story',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _launchExternalUrl(
          'https://docs.google.com/forms/d/e/1FAIpQLScK3L0G9tUslszQ-bu4WT_ITQ0ntbtQbeURHYV9704RH0ux9A/viewform',
        ),
      ),
      HighlightDefinition(
        icon: Icons.workspace_premium_outlined,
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
        icon: Icons.emoji_events_outlined,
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

    final actionItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Iconsax.user_add,
        title: 'Referral',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const ReferralsScreen(), 'Referral'),
      ),
      HighlightDefinition(
        icon: Iconsax.briefcase,
        title: 'Business Deal',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const BusinessDealsScreen(), 'Business Deal'),
      ),
      HighlightDefinition(
        icon: Iconsax.user,
        title: 'P2P Meeting',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const P2PMeetingsScreen(), 'P2P Meeting'),
      ),
      HighlightDefinition(
        icon: Iconsax.message,
        title: 'Testimonial',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const TestimonialsScreen(), 'Testimonial'),
      ),
      HighlightDefinition(
        icon: Iconsax.document_text,
        title: 'Post an Ask',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const MyRequirementsScreen(), 'Post an Ask'),
      ),
      HighlightDefinition(
        icon: Iconsax.link,
        title: 'Log Collaboration',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const FindBuildCollaborationsScreen(),
          'Log Collaboration',
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.personalcard,
        title: 'Collaboration Ask',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const AskFormScreen(), 'Collaboration Ask'),
      ),
      HighlightDefinition(
        icon: Iconsax.location,
        title: 'Register Visitor',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _onActionTap(const RegisterVisitorFormScreen(), 'Register Visitor'),
      ),
      HighlightDefinition(
        icon: Iconsax.status_up,
        title: 'Add Impact',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const AddImpectScreen(), 'Add Impact'),
      ),
      HighlightDefinition(
        icon: Icons.circle,
        title: 'Claim Coins',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(const ClaimYourCoinScreen(), 'Claim Coins'),
      ),
    ];

    final impactItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Iconsax.heart,
        title: 'My Impact Score',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const LifeImpactHistoryScreen(),
          'My Impact Score',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.award,
        title: 'My Badges',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const CoinMilestonesScreen(),
          'My Badges',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.star,
        title: 'My Coins',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _onActionTap(const CoinsScreen(), 'My Coins', isLockable: false),
      ),
      HighlightDefinition(
        icon: Iconsax.link,
        title: 'Collaboration History',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const CollaborationHistoryScreen(),
          'Collaboration History',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.user,
        title: 'My Referrals',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const ReferralsScreen(),
          'My Referrals',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.heart,
        title: 'Gratitude Score',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const SizedBox.shrink(),
          'Gratitude Score',
          isLockable: false,
        ),
      ),
    ];

    final menuItems = <HighlightDefinition>[
      HighlightDefinition(
        icon: Iconsax.document_text,
        title: 'Circulars',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const CircularsScreen(),
          'Circulars',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.gallery,
        title: 'Gallery',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const EventGalleryScreen(),
          'Gallery',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.play_circle,
        title: 'Videos',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const EventVideosScreen(),
          'Videos',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.calendar_1,
        title: 'Meeting Schedule',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const MeetingScheduleScreen(),
          'Meeting Schedule',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.receipt_2,
        title: 'Invoices',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const InvoiceListScreen(),
          'Invoices',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.user_minus,
        title: 'Blocked Users',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const BlockedUsersScreen(),
          'Blocked Users',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.magicpen,
        title: 'Welcome Creative',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () {
          final profileState = context.read<ProfileBloc>().state;
          if (profileState is ProfileSuccess) {
            final profile = profileState.profile;
            _onActionTap(
              WelcomeCreativeTemplateScreen(
                membershipTier: profile.membershipStatus ?? 'Unity Peer',
                memberName: profile.fullName,
                avatarUrl: profile.avatar,
                designation: profile.designation,
                companyName: profile.companyName,
              ),
              'Welcome Creative',
              isLockable: false,
            );
          } else {
            context.read<ProfileBloc>().add(
              const LoadProfileEvent(isOwnProfile: true),
            );
            AppSnackBar.show(context, message: 'Loading welcome creative...');
          }
        },
      ),
      HighlightDefinition(
        icon: Iconsax.star,
        title: 'Rate App',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: _rateApp,
      ),
      HighlightDefinition(
        icon: Iconsax.share,
        title: 'Share App',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: _shareApp,
      ),
      HighlightDefinition(
        icon: Iconsax.setting_2,
        title: 'Settings',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () =>
            _onActionTap(const SettingsScreen(), 'Settings', isLockable: false),
      ),
      HighlightDefinition(
        icon: Iconsax.message_question,
        title: 'Submit Feedback',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const FeedbackScreen(),
          'Submit Feedback',
          isLockable: false,
        ),
      ),
      HighlightDefinition(
        icon: Iconsax.info_circle,
        title: 'Help & Support',
        gradientColors: [AppColor.primary, AppColor.primaryLight],
        onTap: () => _onActionTap(
          const SubmitTicketScreen(),
          'Help & Support',
          isLockable: false,
        ),
      ),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: SharedAppBar(
        titleText: 'Highlights',
        canShowBack: false,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(
              Iconsax.search_normal_1,
              color: AppColor.textPrimary,
            ),
            onPressed: () {
              showSearch(
                context: context,
                delegate: _HighlightsSearchDelegate(
                  context: context,
                  highlightItems: highlightItems,
                  actionItems: actionItems,
                  impactItems: impactItems,
                  menuItems: menuItems,
                  scaleFor: scaleFor,
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          _collaborationsBloc.add(const FetchCollaborationHistoryEvent());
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
              SizedBox(height: scaleFor(16)),
              _buildHighlightsWrap(scaleFor, highlightItems),

              _buildSectionHeader(
                scaleFor,
                'CORE COLLABORATION ACTIONS',
                Iconsax.category,
              ),
              _buildHighlightsWrap(scaleFor, actionItems),

              _buildSectionHeader(
                scaleFor,
                'IMPACT DASHBOARD',
                Iconsax.status_up,
              ),
              _buildHighlightsWrap(scaleFor, impactItems),

              _buildSectionHeader(scaleFor, 'MORE SERVICES', Iconsax.category),
              _buildHighlightsWrap(scaleFor, menuItems),

              const SizedBox(height: 24),
              BlocProvider.value(
                value: _collaborationsBloc,
                child: const LatestCollaborationsWidget(),
              ),
              SizedBox(height: _bottomScrollPadding()),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHighlightsWrap(
    double Function(double) scaleFor,
    List<HighlightDefinition> items,
  ) {
    final screenWidth = MediaQuery.sizeOf(context).width;
    final itemWidth = (screenWidth - scaleFor(32)) / 4;
    final itemHeight = itemWidth * 1.32;

    return Wrap(
      runSpacing: scaleFor(8),
      children: List.generate(items.length, (index) {
        final item = items[index];
        return SizedBox(
          width: itemWidth,
          height: itemHeight,
          child: _ActivityCard(
            scaleFor: scaleFor,
            icon: item.icon,
            title: item.title,
            isLocked: item.locked,
            onTap: item.onTap,
          ),
        );
      }),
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
}

class _ActivityCard extends StatelessWidget {
  final double Function(double) scaleFor;
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool isLocked;

  const _ActivityCard({
    required this.scaleFor,
    required this.icon,
    required this.title,
    required this.onTap,
    required this.isLocked,
  });

  @override
  Widget build(BuildContext context) {
    final containerColor = isLocked
        ? const Color(0xFFF1F3F5)
        : const Color(0xFFF4F7FB);

    final iconColor = isLocked
        ? AppColor.textTertiary
        : (title == 'Logout' ? Colors.redAccent : AppColor.primaryLight);
    final effectiveIcon = isLocked ? Icons.lock_outline_rounded : icon;
    final titleColor = isLocked ? AppColor.textSecondary : AppColor.secondary;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(scaleFor(14)),
        splashColor: (isLocked ? AppColor.textTertiary : AppColor.primary)
            .withValues(alpha: 0.1),
        highlightColor: (isLocked ? AppColor.textTertiary : AppColor.primary)
            .withValues(alpha: 0.05),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.start,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SizedBox(height: scaleFor(6)),
            Container(
              width: scaleFor(52),
              height: scaleFor(52),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: containerColor,
                borderRadius: BorderRadius.circular(scaleFor(14)),
              ),
              child: isLocked
                  ? Icon(
                      Icons.lock_outline_rounded,
                      color: AppColor.textTertiary,
                      size: scaleFor(24),
                    )
                  : title == 'Claim Coins'
                  ? Padding(
                      padding: EdgeInsets.all(scaleFor(8)),
                      child: Image.asset(
                        'assets/coin.png',
                        fit: BoxFit.contain,
                      ),
                    )
                  : Icon(effectiveIcon, color: iconColor, size: scaleFor(24)),
            ),
            SizedBox(height: scaleFor(8)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4.0),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.labelMedium.copyWith(
                  fontWeight: isLocked ? FontWeight.w400 : FontWeight.w500,
                  color: titleColor,
                  letterSpacing: -0.1,
                  fontSize: scaleFor(11.5),
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HighlightsSearchDelegate extends SearchDelegate<void> {
  final BuildContext context;
  final List<HighlightDefinition> highlightItems;
  final List<HighlightDefinition> actionItems;
  final List<HighlightDefinition> impactItems;
  final List<HighlightDefinition> menuItems;
  final double Function(double) scaleFor;

  _HighlightsSearchDelegate({
    required this.context,
    required this.highlightItems,
    required this.actionItems,
    required this.impactItems,
    required this.menuItems,
    required this.scaleFor,
  });

  List<HighlightDefinition> get _allItems => [
    ...highlightItems,
    ...actionItems,
    ...impactItems,
    ...menuItems,
  ];

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear_rounded, color: AppColor.textPrimary),
          onPressed: () {
            query = '';
            showSuggestions(context);
          },
        )
      else
        IconButton(
          icon: const Icon(Icons.close_rounded, color: AppColor.textPrimary),
          onPressed: () {
            close(context, null);
          },
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return const SizedBox.shrink();
  }

  @override
  Widget buildResults(BuildContext context) {
    return _buildSearchResults();
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return _buildSearchResults();
  }

  Widget _buildSearchResults() {
    final filtered = _allItems.where((item) {
      return item.title.toLowerCase().contains(query.toLowerCase());
    }).toList();

    if (filtered.isEmpty) {
      return Center(
        child: Text(
          'No results found',
          style: AppTypography.body.copyWith(color: AppColor.textSecondary),
        ),
      );
    }

    return Material(
      color: Colors.white,
      child: ListView.builder(
        itemCount: filtered.length,
        padding: EdgeInsets.symmetric(vertical: scaleFor(8)),
        itemBuilder: (context, index) {
          final item = filtered[index];
          final containerColor = item.locked
              ? const Color(0xFFF1F3F5)
              : const Color(0xFFF4F7FB);

          final iconColor = item.locked
              ? AppColor.textTertiary
              : (item.title == 'Logout' ? Colors.redAccent : AppColor.primary);
          final effectiveIcon = item.locked
              ? Icons.lock_outline_rounded
              : item.icon;
          final titleColor = item.locked
              ? AppColor.textSecondary
              : AppColor.secondary;

          return ListTile(
            leading: Container(
              width: scaleFor(40),
              height: scaleFor(40),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: containerColor,
                borderRadius: BorderRadius.circular(scaleFor(10)),
              ),
              child: item.locked
                  ? Icon(
                      Icons.lock_outline_rounded,
                      color: AppColor.textTertiary,
                      size: scaleFor(20),
                    )
                  : item.title == 'Claim Coins'
                  ? Padding(
                      padding: EdgeInsets.all(scaleFor(6)),
                      child: Image.asset(
                        'assets/coin.png',
                        fit: BoxFit.contain,
                      ),
                    )
                  : Icon(effectiveIcon, color: iconColor, size: scaleFor(20)),
            ),
            title: Text(
              item.title,
              style: AppTypography.body.copyWith(
                fontWeight: item.locked ? FontWeight.w400 : FontWeight.w500,
                color: titleColor,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: AppColor.textSecondary,
              size: scaleFor(24),
            ),
            onTap: () {
              close(context, null);
              item.onTap();
            },
          );
        },
      ),
    );
  }
}
