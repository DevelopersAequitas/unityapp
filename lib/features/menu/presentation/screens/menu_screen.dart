import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart'; 
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
import 'package:unity/screen/debug_notifications_screen.dart';
import 'package:unity/features/support/presentation/screens/submit_ticket_screen.dart';
import 'package:unity/features/meetings/presentation/screens/meeting_schedule_screen.dart';
import 'package:unity/features/menu/presentation/bloc/menu_bloc.dart';
import 'package:unity/features/menu/presentation/bloc/menu_event.dart';
import 'package:unity/features/menu/presentation/bloc/menu_state.dart';
import 'package:unity/features/menu/presentation/widgets/menu_item_tile.dart';
import 'package:unity/features/menu/presentation/widgets/menu_social_section.dart';
import 'package:unity/features/profile/presentation/bloc/profile_bloc.dart';
import 'package:unity/features/profile/presentation/bloc/profile_state.dart';
import 'package:unity/features/impact/presentation/screens/last_month_activity_screen.dart';
import 'package:unity/features/collaborations/presentation/screens/collaborations_hub_screen.dart';
import 'package:unity/features/welcome_creative/presentation/screens/welcome_creative_template_screen.dart';
import 'package:unity/features/feedback/presentation/screens/feedback_screen.dart';
import 'package:unity/screen/blocked_users_screen.dart';
import 'package:unity/screen/circulars_screen.dart';
import 'package:unity/screen/event_gallery_screen.dart';
import 'package:unity/screen/invoice_list_screen.dart';
import 'package:unity/screen/settings_screen.dart';
import 'package:unity/screen/event_videos_screen.dart';
import 'package:unity/screen/tutorials_screen.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/utils/dialog_utils.dart';
import 'package:unity/utils/app_sharing_utils.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MenuBloc()..add(LoadMenuData()),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: SharedAppBar(titleText: 'Menu'),
        body: SingleChildScrollView(
          child: Column(
            children: [
              // Menu Items
              BlocBuilder<MenuBloc, MenuState>(
                builder: (context, state) {
                  final meetingCount = (state is MenuLoaded)
                      ? state.meetingRequestsCount
                      : 0;

                  return Column(
                    children: [
                      MenuItemTile(
                        icon: Iconsax.document_text,
                        title: 'Circulars',
                        onTap: () =>
                            _navigate(context, const CircularsScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.gallery,
                        title: 'Gallery',
                        onTap: () =>
                            _navigate(context, const EventGalleryScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.play_circle,
                        title: 'Videos',
                        onTap: () => _navigate(
                          context,
                          const EventVideosScreen(),
                        ),
                      ),
                      MenuItemTile(
                        icon: Iconsax.video_play,
                        title: 'Tutorials',
                        onTap: () => _navigate(
                          context,
                          const TutorialsScreen(),
                        ),
                      ),
                      MenuItemTile(
                        icon: Iconsax.calendar_1,
                        title: 'Meeting Schedule',
                        badgeCount: meetingCount,
                        onTap: () =>
                            _navigate(context, const MeetingScheduleScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.receipt_2,
                        title: 'Invoices',
                        onTap: () =>
                            _navigate(context, const InvoiceListScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.user_minus,
                        title: 'Blocked Users',
                        onTap: () =>
                            _navigate(context, const BlockedUsersScreen()),
                      ),
                      BlocBuilder<ProfileBloc, ProfileState>(
                        builder: (context, profileState) {
                          final profile = profileState is ProfileSuccess
                              ? profileState.profile
                              : null;
                          return MenuItemTile(
                            icon: Iconsax.magicpen,
                            title: 'Welcome Creative',
                            onTap: () {
                              if (profile == null) return;
                              _navigate(
                                context,
                                WelcomeCreativeTemplateScreen(
                                  membershipTier:
                                      profile.membershipStatus ?? 'Unity Peer',
                                  memberName: profile.fullName,
                                  avatarUrl: profile.avatar,
                                  designation: profile.designation,
                                  companyName: profile.companyName,
                                ),
                              );
                            },
                          );
                        },
                      ),
                      MenuItemTile(
                        icon: Iconsax.activity,
                        title: 'Last Month Activity',
                        onTap: () => _navigate(context, const LastMonthActivityScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.star,
                        title: 'Rate App',
                        onTap: () => AppSharingUtils.rateApp(context),
                      ),
                      MenuItemTile(
                        icon: Iconsax.share,
                        title: 'Share App',
                        onTap: () => AppSharingUtils.shareApp(),
                      ),
                      MenuItemTile(
                        icon: Iconsax.setting_2,
                        title: 'Settings',
                        onTap: () => _navigate(context, const SettingsScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.message_question,
                        title: 'Submit Feedback',
                        onTap: () => _navigateWithFeedbackRefresh(context),
                      ),
                      MenuItemTile(
                        icon: Iconsax.info_circle,
                        title: 'Help & Support',
                        onTap: () => _navigate(context, const SubmitTicketScreen()),
                      ),
                      MenuItemTile(
                        icon: Iconsax.link,
                        title: 'Collaborations',
                        onTap: () =>
                            _navigate(context, const CollaborationsHubScreen(initialTabIndex: 2)),
                      ),
                      // if (kDebugMode)
                      //   MenuItemTile(
                      //     icon: Iconsax.code,
                      //     title: 'Debug Notifications',
                      //     onTap: () =>
                      //         _navigate(context, const DebugNotificationsScreen()),
                      //   ),
                      MenuItemTile(
                        icon: Iconsax.logout,
                        title: 'Logout',
                        color: Colors.redAccent,
                        onTap: () => _showLogoutDialog(context),
                      ),
                    ],
                  );
                },
              ),

              // Social Links
              const MenuSocialSection(),
            ],
          ),
        ),
      ),
    );
  }

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (context) => screen));
  }

  void _navigateWithFeedbackRefresh(BuildContext context) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const FeedbackScreen()),
    );
    if (!context.mounted) return;
    try {
      context.read<CoinBloc>().add(const RefreshCoinsEvent());
    } catch (_) {}
  }

  void _showLogoutDialog(BuildContext context) {
    DialogUtils.showLogoutDialog(context);
  }
}
