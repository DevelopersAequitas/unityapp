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
import 'package:unity/screen/invoice_list_screen.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/screen/settings_screen.dart';
import 'package:unity/features/feedback/presentation/screens/feedback_screen.dart';
import 'package:unity/features/support/presentation/screens/submit_ticket_screen.dart';
import 'package:unity/utils/app_sharing_utils.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/features/peers/presentation/screens/events_screen.dart';
import 'package:unity/features/highlights/presentation/screens/leadership_certification_screen.dart';
import 'package:unity/features/highlights/presentation/screens/entrepreneur_certification_screen.dart';
import 'package:unity/features/highlights/presentation/screens/become_a_speaker_screen.dart';
import 'package:unity/features/highlights/presentation/screens/become_a_mentor_screen.dart';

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

  const GridSectionDefinition({
    required this.title,
    required this.items,
  });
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
            icon: Icons.people_rounded,
            title: 'My Referrals',
            onTap: () => navigate(const MyNetworkScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.heart5,
            title: 'Gratitude Script',
            onTap: () => navigate(const GratitudeScriptScreen()),
          ),
          GridItemDefinition(
            icon: Icons.forum_rounded,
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
            icon: Icons.assignment_rounded,
            title: 'Open Requirement',
            onTap: () => navigate(const IncompletedRequirementsScreen()),
          ),
          GridItemDefinition(
            icon: Icons.link_rounded,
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
            icon: Icons.leaderboard_rounded,
            title: 'Leadership role',
            onTap: openLeadership,
          ),
          GridItemDefinition(
            icon: Icons.person_add_rounded,
            title: 'Recommend a peer',
            onTap: openRecommendPeer,
          ),
          GridItemDefinition(
            icon: Icons.school_rounded,
            title: 'Become a mentor',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BecomeAMentorScreen(),
                  ),
                );
              }
            },
          ),
          GridItemDefinition(
            icon: Icons.mic_rounded,
            title: 'Become a speaker',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const BecomeASpeakerScreen(),
                  ),
                );
              }
            },
          ),
          GridItemDefinition(
            icon: Icons.handshake_rounded,
            title: 'Partner with us',
            onTap: () => launchUrl('https://peersglobal.com/partner-with-us/'),
          ),
          GridItemDefinition(
            icon: Icons.article_rounded,
            title: 'Share your SME story',
            onTap: () => launchUrl(
              'https://docs.google.com/forms/d/e/1FAIpQLScK3L0G9tUslszQ-bu4WT_ITQ0ntbtQbeURHYV9704RH0ux9A/viewform',
            ),
          ),
          GridItemDefinition(
            icon: Icons.workspace_premium_rounded,
            title: 'Leadership certificate',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LeadershipCertificationScreen(),
                  ),
                );
              }
            },
          ),
          GridItemDefinition(
            icon: Icons.emoji_events_rounded,
            title: 'Entrepreneur certificate',
            onTap: () async {
              await AccessControlService.refreshFromServerIfPossible();
              if (AccessControlService.isFreePeer) {
                if (context.mounted) showSubscriptionBottomSheet(context);
                return;
              }
              if (context.mounted) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EntrepreneurCertificationScreen(),
                  ),
                );
              }
            },
          ),
        ],
      ),
      GridSectionDefinition(
        title: 'Core Collaboration Actions',
        items: [
          GridItemDefinition(
            icon: Icons.person_add_outlined,
            title: 'Referral',
            onTap: () => lockableNavigate(const ReferralsScreen(), 'Referral', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.business_center_outlined,
            title: 'Business Deal',
            onTap: () => lockableNavigate(const BusinessDealsScreen(), 'Business Deal', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.people_outline_rounded,
            title: 'P2P Meeting',
            onTap: () => lockableNavigate(const P2PMeetingsScreen(), 'P2P Meeting'),
          ),
          GridItemDefinition(
            icon: Icons.rate_review_outlined,
            title: 'Testimonial',
            onTap: () => lockableNavigate(const TestimonialsScreen(), 'Testimonial', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.campaign_outlined,
            title: 'Post an Ask',
            onTap: () => lockableNavigate(const MyRequirementsScreen(), 'Post an Ask', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.handshake_outlined,
            title: 'Apply Collaboration',
            onTap: () => lockableNavigate(const FindBuildCollaborationsScreen(), 'Apply Collaboration'),
          ),
          GridItemDefinition(
            icon: Icons.group_add_outlined,
            title: 'Collaboration Ask',
            onTap: () => lockableNavigate(const AskFormScreen(), 'Collaboration Ask', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.person_pin_circle_outlined,
            title: 'Register Visitor',
            onTap: () => lockableNavigate(const RegisterVisitorFormScreen(), 'Register Visitor', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.add_task_outlined,
            title: 'Add Impact',
            onTap: () => lockableNavigate(const AddImpectScreen(), 'Add Impact', refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.circle,
            title: 'Claim Coins',
            assetIconPath: 'assets/coin.png',
            onTap: () => lockableNavigate(const ClaimYourCoinScreen(), 'Claim Coins', refreshCoins: true),
          ),
        ],
      ),
      GridSectionDefinition(
        title: 'Impact Dashboard',
        items: [
          GridItemDefinition(
            icon: Icons.favorite_outline_rounded,
            title: 'My Impact Score',
            onTap: () => navigate(const LifeImpactHistoryScreen()),
          ),
          GridItemDefinition(
            icon: Icons.emoji_events_outlined,
            title: 'My Badges',
            onTap: () => navigate(const CoinMilestonesScreen()),
          ),
          GridItemDefinition(
            icon: Icons.monetization_on_outlined,
            title: 'My Coins',
            onTap: () => navigate(const CoinsScreen(), refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.history_rounded,
            title: 'Collaboration History',
            onTap: () => navigate(const CollaborationHistoryScreen()),
          ),
          GridItemDefinition(
            icon: Icons.share_location_outlined,
            title: 'My Referrals',
            onTap: () => navigate(const ReferralsScreen(), refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Icons.volunteer_activism_outlined,
            title: 'Gratitude Score',
            onTap: () {
              AppSnackBar.show(context, message: 'Gratitude Score feature coming soon!');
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
            icon: Iconsax.receipt_2,
            title: 'Invoices',
            onTap: () => navigate(const InvoiceListScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.user_minus,
            title: 'Blocked Users',
            onTap: () => navigate(const BlockedUsersScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.magicpen,
            title: 'Welcome Creative',
            onTap: () {
              if (profile == null) {
                AppSnackBar.show(context, message: 'Profile details loading...');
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
            icon: Iconsax.star,
            title: 'Rate App',
            onTap: () => AppSharingUtils.rateApp(context),
          ),
          GridItemDefinition(
            icon: Iconsax.share,
            title: 'Share App',
            onTap: () => AppSharingUtils.shareApp(),
          ),
          GridItemDefinition(
            icon: Iconsax.setting_2,
            title: 'Settings',
            onTap: () => navigate(const SettingsScreen()),
          ),
          GridItemDefinition(
            icon: Iconsax.message_question,
            title: 'Submit Feedback',
            onTap: () => navigate(const FeedbackScreen(), refreshCoins: true),
          ),
          GridItemDefinition(
            icon: Iconsax.info_circle,
            title: 'Help & Support',
            onTap: () => navigate(const SubmitTicketScreen()),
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
