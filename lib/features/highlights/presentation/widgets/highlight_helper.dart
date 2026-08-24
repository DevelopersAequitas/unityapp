import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/vyapaar_jagat/presentation/screens/vyapaar_jagat_story_screen.dart';
import 'package:unity/services/app_config_service.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';

import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/screen/my_network_screen.dart';
import 'package:unity/features/introduced_peers/presentation/screens/introduced_peers_screen.dart';
import 'package:unity/screen/tutorials_screen.dart';
import 'package:unity/features/impact/presentation/screens/gratitude_script_screen.dart';
import 'package:unity/features/impact/presentation/screens/last_month_activity_screen.dart';
import 'package:unity/screen/chat_list_screen.dart';
import 'package:unity/features/requirements/presentation/screens/incompleted_requirements_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaborations_hub_screen.dart';
import 'package:unity/features/referrals/presentation/screens/referrals_screen.dart';
import 'package:unity/screen/business_deals_screen.dart';
import 'package:unity/features/p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import 'package:unity/features/testimonials/presentation/screens/testimonials_screen.dart';
import 'package:unity/features/requirements/presentation/screens/my_requirements_screen.dart';
// consolidated to CollaborationsHubScreen
import 'package:unity/screen/ask_form_screen.dart';
import 'package:unity/screen/register_visitor_form_screen.dart';
import 'package:unity/features/impact/presentation/screens/add_impact_screen.dart';
import 'package:unity/features/mentor_speaker/presentation/screens/become_a_mentor_form_screen.dart';
import 'package:unity/features/mentor_speaker/presentation/screens/become_a_speaker_form_screen.dart';
import 'package:unity/screen/claim_your_coin_screen.dart';
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/coin_milestones_screen.dart';
import 'package:unity/screen/coins_screen.dart';
// consolidated to CollaborationsHubScreen
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/event_videos_screen.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/features/highlights/presentation/screens/partner_with_us_screen.dart';
import 'package:unity/features/highlights/presentation/screens/entrepreneur_certification_screen.dart';
import 'package:unity/features/highlights/presentation/screens/leadership_certification_screen.dart';
import 'package:unity/screen/leadership_interest_form_screen.dart';
import 'package:unity/screen/recommend_peer_form_screen.dart';

class GridItemDefinition {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? assetIconPath;
  final bool locked;
  final int? badgeCount;
  final String? featureKey;

  const GridItemDefinition({
    required this.icon,
    required this.title,
    required this.onTap,
    this.assetIconPath,
    this.locked = false,
    this.badgeCount,
    this.featureKey,
  });
}

class GridSectionDefinition {
  final String title;
  final List<GridItemDefinition> items;

  const GridSectionDefinition({required this.title, required this.items});
}

class HighlightHelper {
  static List<GridSectionDefinition> getSections(
    BuildContext context, {
    required Function(String) launchUrl,
    required ProfileEntity? profile,
    int? meetingRequestsCount,
    bool includeLogout = true,
  }) {
    Future<void> navigate(Widget screen, {bool refreshCoins = false}) async {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => screen),
      );
      if (refreshCoins && context.mounted) {
        try {
          context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
        } catch (_) {}
      }
    }

    Future<void> lockableNavigate(
      Widget screen,
      String title, {
      bool refreshCoins = false,
      bool isLockable = true,
    }) async {
      if (isLockable) {
        await AccessControlService.refreshFromServerIfPossible();
        if (AccessControlService.isFreePeer) {
          final allowedTitles = {
            'Referral',
            'Testimonial',
            'Business Deal',
            'P2P Meeting',
            'Post an Ask',
            'Apply Collaboration',
            'Collaboration Ask',
            'Register Visitor',
          };
          if (!allowedTitles.contains(title)) {
            if (context.mounted) {
              await showSubscriptionBottomSheet(context);
            }
            return;
          }
        }
      }
      if (context.mounted) {
        await navigate(screen, refreshCoins: refreshCoins);
      }
    }

    final allSections = [
      GridSectionDefinition(
        title: 'Highlights',
        items: [
          GridItemDefinition(
            icon: Iconsax.crown,
            title: 'Top Community Builders',
            featureKey: 'introduced_peers',
            onTap: () => navigate(const IntroducedPeersScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.calendar_2,
            title: 'Events',
            featureKey: 'events',
            onTap: () => navigate(const EventsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.people,
            title: 'Invite Friends',
            featureKey: 'invite_friends',
            onTap: () => navigate(const MyNetworkScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.heart,
            title: 'Gratitude Script',
            featureKey: 'gratitude_score',
            onTap: () => navigate(const GratitudeScriptScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.activity,
            title: 'Last Month Activity',
            featureKey: 'last_month_activity',
            onTap: () => navigate(const LastMonthActivityScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.messages_1,
            title: 'Circle Chat',
            featureKey: 'chat_messaging',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                navigate(const ChatListScreen(initialIndex: 1));
              }
            },
          ),
          GridItemDefinition(
            icon: Iconsax.document_text,
            title: 'Open Requirement',
            featureKey: 'requirements',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) {
                  await showSubscriptionBottomSheet(context);
                }
                return;
              }
              if (context.mounted) {
                navigate(const IncompletedRequirementsScreen());
              }
            },
          ),
          GridItemDefinition(
            icon: Iconsax.link,
            title: 'Collaborations',
            featureKey: 'collaborations',
            onTap: () =>
                navigate(const CollaborationsHubScreen(initialTabIndex: 0)),
          ),
          GridItemDefinition(
            icon: Iconsax.teacher,
            title: 'Leadership Role',
            featureKey: 'leadership_form',
            onTap: () => navigate(const LeadershipInterestFormScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.user_add,
            title: 'Recommend a Peer',
            featureKey: 'recommend_peer',
            onTap: () => navigate(const RecommendPeerFormScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.award,
            title: 'Become a Mentor',
            featureKey: 'become_mentor',
            onTap: () => navigate(const BecomeAMentorFormScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.microphone,
            title: 'Become a Speaker',
            featureKey: 'become_speaker',
            onTap: () => navigate(const BecomeASpeakerFormScreen()),
          ),
          GridItemDefinition(
            icon: Icons.handshake_outlined,
            title: 'Partner With Us',
            featureKey: 'partner_with_us',
            onTap: () => navigate(PartnerWithUsScreen(profile: profile)),
          ),
          GridItemDefinition(
            icon: Iconsax.book_1,
            title: 'Vyapaar Jagat Story',
            featureKey: 'sme_story',
            onTap: () => navigate(const VyapaarJagatStoryScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.verify,
            title: 'Leadership Certificate',
            featureKey: 'leadership_certificate',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                navigate(LeadershipCertificationScreen(profile: profile));
              }
            },
          ),
          GridItemDefinition(
            icon: Iconsax.cup,
            title: 'Entrepreneur Certificate',
            featureKey: 'entrepreneur_certificate',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                navigate(EntrepreneurCertificationScreen(profile: profile));
              }
            },
          ),
        ],
      ),
      GridSectionDefinition(
        title: 'Core Collaboration Actions',
        items: [
          GridItemDefinition(
            icon: Iconsax.user_tick,
            title: 'Referral',
            featureKey: 'referrals',
            onTap: () => lockableNavigate(
              const ReferralsScreen(),
              'Referral',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.briefcase,
            title: 'Business Deal',
            featureKey: 'business_deals',
            onTap: () => lockableNavigate(
              const BusinessDealsScreen(),
              'Business Deal',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.profile_2user,
            title: 'P2P Meeting',
            featureKey: 'p2p_meetings',
            onTap: () =>
                lockableNavigate(const P2PMeetingsScreen(), 'P2P Meeting'),
          ),
          GridItemDefinition(
            icon: Iconsax.like_dislike,
            title: 'Testimonial',
            featureKey: 'testimonials',
            onTap: () => lockableNavigate(
              const TestimonialsScreen(),
              'Testimonial',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.message_add,
            title: 'Post an Ask',
            featureKey: 'requirements',
            onTap: () => lockableNavigate(
              const MyRequirementsScreen(),
              'Post an Ask',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.refresh,
            title: 'Apply Collaboration',
            featureKey: 'collaborations',
            onTap: () => lockableNavigate(
              const CollaborationsHubScreen(initialTabIndex: 1),
              'Apply Collaboration',
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.message_question,
            title: 'Collaboration Ask',
            featureKey: 'collaboration_ask',
            onTap: () => lockableNavigate(
              const AskFormScreen(),
              'Collaboration Ask',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.profile_add,
            title: 'Register Visitor',
            featureKey: 'visitor_registration',
            onTap: () => lockableNavigate(
              const RegisterVisitorFormScreen(),
              'Register Visitor',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.activity,
            title: 'Add Impact',
            featureKey: 'add_impact',
            onTap: () => lockableNavigate(
              const AddImpactScreen(),
              'Add Impact',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.coin,
            title: 'Claim Coins',
            featureKey: 'claim_coins',
            assetIconPath: 'assets/coin.png',
            onTap: () => lockableNavigate(
              const ClaimYourCoinScreen(),
              'Claim Coins',
              refreshCoins: true,
            ),
          ),
        ],
      ),
      GridSectionDefinition(
        title: 'Impact Dashboard',
        items: [
          GridItemDefinition(
            icon: Iconsax.status,
            title: 'My Impact Score',
            featureKey: 'impact_score',
            onTap: () => navigate(const LifeImpactHistoryScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.medal,
            title: 'My Badges',
            featureKey: 'badges',
            onTap: () => navigate(const CoinMilestonesScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.empty_wallet,
            title: 'My Coins',
            featureKey: 'coins_wallet',
            onTap: () => navigate(const CoinsScreen(), refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Iconsax.clock,
            title: 'Collaboration History',
            featureKey: 'collaborations',
            onTap: () =>
                navigate(const CollaborationsHubScreen(initialTabIndex: 2)),
          ),
        ],
      ),
      GridSectionDefinition(
        title: 'Menu / More Options',
        items: [
          GridItemDefinition(
            icon: Iconsax.notification,
            title: 'Circulars',
            featureKey: 'circulars',
            onTap: () => navigate(const CircularsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.gallery,
            title: 'Gallery',
            featureKey: 'gallery',
            onTap: () => navigate(const EventGalleryScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.play_circle,
            title: 'Videos',
            featureKey: 'videos',
            onTap: () => navigate(const EventVideosScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.video_play,
            title: 'Tutorials',
            featureKey: 'videos',
            onTap: () => navigate(const TutorialsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.calendar_1,
            title: 'Meeting Schedule',
            featureKey: 'meeting_schedule',
            badgeCount: meetingRequestsCount,
            onTap: () => navigate(const MeetingScheduleScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.magicpen,
            title: 'Welcome Creative',
            featureKey: 'welcome_creative',
            onTap: () {
              if (profile == null) {
                AppSnackBar.show(
                  context,
                  message: 'Profile details loading...',
                );
                return;
              }
              navigate(
                WelcomeCreativeTemplateScreen(
                  membershipTier: profile.membershipStatus ?? 'Unity Peer',
                  memberName: profile.fullName,
                  avatarUrl: profile.avatar,
                  designation: profile.designation,
                  companyName: profile.companyName,
                ),
              );
            },
          ),
          if (includeLogout)
            GridItemDefinition(
              icon: Iconsax.logout,
              title: 'Logout',
              onTap: () => DialogUtils.showLogoutDialog(context),
            ),
        ],
      ),
    ];

    return allSections.map((section) {
      final sectionTitle = AppConfigService.instance.translate(
        section.title.toLowerCase().replaceAll(' ', '_'),
        section.title,
      );
      return GridSectionDefinition(
        title: sectionTitle,
        items: section.items.where((item) {
          if (item.featureKey == null) return true;
          return AppConfigService.instance.isFeatureEnabled(item.featureKey!);
        }).map((item) {
          final itemTitle = AppConfigService.instance.translate(
            item.featureKey ?? item.title.toLowerCase().replaceAll(' ', '_'),
            item.title,
          );
          return GridItemDefinition(
            icon: item.icon,
            title: itemTitle,
            onTap: item.onTap,
            assetIconPath: item.assetIconPath,
            locked: item.locked,
            badgeCount: item.badgeCount,
            featureKey: item.featureKey,
          );
        }).toList(),
      );
    }).where((section) => section.items.isNotEmpty).toList();
  }
}
