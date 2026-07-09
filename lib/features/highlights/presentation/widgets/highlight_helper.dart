import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/shared_widgets/app_snackbar.dart';
import 'package:unity/services/access_control_service.dart';
import 'package:unity/widgets/subscription_bottom_sheet.dart';
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';

import 'package:unity/features/profile/domain/entities/profile_entity.dart';
import 'package:unity/screen/my_network_screen.dart';
import 'package:unity/features/impact/presentation/screens/gratitude_script_screen.dart';
import 'package:unity/screen/chat_list_screen.dart';
import 'package:unity/features/requirements/presentation/screens/incompleted_requirements_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/incompleted_collaborations_screen.dart';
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
import 'package:unity/screen/life_impact_history_screen.dart';
import 'package:unity/screen/coin_milestones_screen.dart';
import 'package:unity/screen/coins_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaboration_history_screen.dart';
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/event_videos_screen.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';

class GridItemDefinition {
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final String? assetIconPath;
  final bool locked;

  const GridItemDefinition({
    required this.icon,
    required this.title,
    required this.onTap,
    this.assetIconPath,
    this.locked = false,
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
    required VoidCallback openRecommendPeer,
    required VoidCallback openLeadership,
    required Function(String) launchUrl,
    required ProfileEntity? profile,
    bool includeLogout = true,
  }) {
    Future<void> navigate(Widget screen, {bool refreshCoins = false}) async {
      await Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => screen),
      );
      if (refreshCoins && context.mounted) {
        try {
          context.read<CoinBloc>().add(const RefreshCoinsEvent());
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
          final allowedTitles = {'Referral', 'Testimonial'};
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

    return [
      GridSectionDefinition(
        title: 'Highlights',
        items: [
          GridItemDefinition(
            icon: Iconsax.calendar_2,
            title: 'Events',
            onTap: () => navigate(const EventsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.people,
            title: 'Reafer A Friend',
            onTap: () => navigate(const MyNetworkScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.heart,
            title: 'Gratitude Script',
            onTap: () => navigate(const GratitudeScriptScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.messages_1,
            title: 'Circle chat',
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
            onTap: () => navigate(const IncompletedRequirementsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.link,
            title: 'Collaborations',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                navigate(const IncompletedCollaborationsScreen());
              }
            },
          ),
          GridItemDefinition(
            icon: Iconsax.teacher,
            title: 'Leadership role',
            onTap: openLeadership,
          ),
          GridItemDefinition(
            icon: Iconsax.user_add,
            title: 'Recommend a peer',
            onTap: openRecommendPeer,
          ),
          GridItemDefinition(
            icon: Iconsax.award,
            title: 'Become a mentor',
            onTap: () => launchUrl('https://peersglobal.com/become-a-mentor/'),
          ),
          GridItemDefinition(
            icon: Iconsax.microphone,
            title: 'Become a speaker',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              launchUrl('https://peersglobal.com/become-a-speaker/');
            },
          ),
          GridItemDefinition(
            icon: Iconsax.hierarchy,
            title: 'Partner with us',
            onTap: () => launchUrl('https://peersglobal.com/partner-with-us/'),
          ),
          GridItemDefinition(
            icon: Iconsax.story,
            title: 'Share your SME story',
            onTap: () => launchUrl(
              'https://docs.google.com/forms/d/e/1FAIpQLScK3L0G9tUslszQ-bu4WT_ITQ0ntbtQbeURHYV9704RH0ux9A/viewform',
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.award,
            title: 'Leadership certificate',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              launchUrl('https://peersglobal.com/leadership-certification/');
            },
          ),
          GridItemDefinition(
            icon: Iconsax.award,
            title: 'Entrepreneur certificate',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              launchUrl('https://peersglobal.com/entrepreneur-certification/');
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
            onTap: () => lockableNavigate(
              const ReferralsScreen(),
              'Referral',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.briefcase,
            title: 'Business Deal',
            onTap: () => lockableNavigate(
              const BusinessDealsScreen(),
              'Business Deal',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.people,
            title: 'P2P Meeting',
            onTap: () =>
                lockableNavigate(const P2PMeetingsScreen(), 'P2P Meeting'),
          ),
          GridItemDefinition(
            icon: Iconsax.like_dislike,
            title: 'Testimonial',
            onTap: () => lockableNavigate(
              const TestimonialsScreen(),
              'Testimonial',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.message_add,
            title: 'Post an Ask',
            onTap: () => lockableNavigate(
              const MyRequirementsScreen(),
              'Post an Ask',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.refresh,
            title: 'Apply Collaboration',
            onTap: () => lockableNavigate(
              const FindBuildCollaborationsScreen(),
              'Apply Collaboration',
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.people,
            title: 'Collaboration Ask',
            onTap: () => lockableNavigate(
              const AskFormScreen(),
              'Collaboration Ask',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.profile_add,
            title: 'Register Visitor',
            onTap: () => lockableNavigate(
              const RegisterVisitorFormScreen(),
              'Register Visitor',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.activity,
            title: 'Add Impact',
            onTap: () => lockableNavigate(
              const AddImpectScreen(),
              'Add Impact',
              refreshCoins: true,
            ),
          ),
          GridItemDefinition(
            icon: Iconsax.coin,
            title: 'Claim Coins',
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
            onTap: () => navigate(const LifeImpactHistoryScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.medal,
            title: 'My Badges',
            onTap: () => navigate(const CoinMilestonesScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.empty_wallet,
            title: 'My Coins',
            onTap: () => navigate(const CoinsScreen(), refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Iconsax.clock,
            title: 'Collaboration History',
            onTap: () => navigate(const CollaborationHistoryScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.share,
            title: 'My Referrals',
            onTap: () => navigate(const ReferralsScreen(), refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Iconsax.heart,
            title: 'Gratitude Score',
            onTap: () {
              AppSnackBar.show(
                context,
                message: 'Gratitude Score feature coming soon!',
              );
            },
          ),
        ],
      ),
      GridSectionDefinition(
        title: 'Menu / More Options',
        items: [
          GridItemDefinition(
            icon: Iconsax.document_text,
            title: 'Circulars',
            onTap: () => navigate(const CircularsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.gallery,
            title: 'Gallery',
            onTap: () => navigate(const EventGalleryScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.play_circle,
            title: 'Videos',
            onTap: () => navigate(const EventVideosScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.calendar_1,
            title: 'Meeting Schedule',
            onTap: () => navigate(const MeetingScheduleScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.magicpen,
            title: 'Welcome Creative',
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
          GridItemDefinition(
            icon: Iconsax.link,
            title: 'Collaborations',
            onTap: () => navigate(const CollaborationHistoryScreen()),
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
  }
}
