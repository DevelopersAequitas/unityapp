import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart'; 
import 'package:unity/bloc/coin/coin_bloc.dart';
import 'package:unity/bloc/coin/coin_event.dart';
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
import 'package:unity/services/app_config_service.dart';

class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => MenuBloc()..add(LoadMenuData()),
      child: Scaffold(
        backgroundColor: const Color(0xFFF8F9FA),
        appBar: SharedAppBar(
          titleText: AppConfigService.instance.translate('menu', 'Menu'),
        ),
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
                      if (AppConfigService.instance.isFeatureEnabled('circulars'))
                        MenuItemTile(
                          icon: Iconsax.document_text,
                          title: AppConfigService.instance.translate(
                            'circulars',
                            'Circulars',
                          ),
                          onTap: () =>
                              _navigate(context, const CircularsScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('gallery'))
                        MenuItemTile(
                          icon: Iconsax.gallery,
                          title: AppConfigService.instance.translate(
                            'gallery',
                            'Gallery',
                          ),
                          onTap: () =>
                              _navigate(context, const EventGalleryScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('videos'))
                        MenuItemTile(
                          icon: Iconsax.play_circle,
                          title: AppConfigService.instance.translate(
                            'videos',
                            'Videos',
                          ),
                          onTap: () => _navigate(
                            context,
                            const EventVideosScreen(),
                          ),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('tutorials'))
                        MenuItemTile(
                          icon: Iconsax.video_play,
                          title: AppConfigService.instance.translate(
                            'tutorials',
                            'Tutorials',
                          ),
                          onTap: () => _navigate(
                            context,
                            const TutorialsScreen(),
                          ),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('meeting_schedule'))
                        MenuItemTile(
                          icon: Iconsax.calendar_1,
                          title: AppConfigService.instance.translate(
                            'meeting_schedule',
                            'Meeting Schedule',
                          ),
                          badgeCount: meetingCount,
                          onTap: () =>
                              _navigate(context, const MeetingScheduleScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('invoices'))
                        MenuItemTile(
                          icon: Iconsax.receipt_2,
                          title: AppConfigService.instance.translate(
                            'invoices',
                            'Invoices',
                          ),
                          onTap: () =>
                              _navigate(context, const InvoiceListScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('blocked_users'))
                        MenuItemTile(
                          icon: Iconsax.user_minus,
                          title: AppConfigService.instance.translate(
                            'blocked_users',
                            'Blocked Users',
                          ),
                          onTap: () =>
                              _navigate(context, const BlockedUsersScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('welcome_creative'))
                        BlocBuilder<ProfileBloc, ProfileState>(
                          builder: (context, profileState) {
                            final profile = profileState is ProfileSuccess
                                ? profileState.profile
                                : null;
                            return MenuItemTile(
                              icon: Iconsax.magicpen,
                              title: AppConfigService.instance.translate(
                                'welcome_creative',
                                'Welcome Creative',
                              ),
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
                      if (AppConfigService.instance.isFeatureEnabled('last_month_activity'))
                        MenuItemTile(
                          icon: Iconsax.activity,
                          title: AppConfigService.instance.translate(
                            'last_month_activity',
                            'Last Month Activity',
                          ),
                          onTap: () => _navigate(context, const LastMonthActivityScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('rate_app'))
                        MenuItemTile(
                          icon: Iconsax.star,
                          title: AppConfigService.instance.translate(
                            'rate_app',
                            'Rate App',
                          ),
                          onTap: () => AppSharingUtils.rateApp(context),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('share_app'))
                        MenuItemTile(
                          icon: Iconsax.share,
                          title: AppConfigService.instance.translate(
                            'share_app',
                            'Share App',
                          ),
                          onTap: () => AppSharingUtils.shareApp(),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('settings'))
                        MenuItemTile(
                          icon: Iconsax.setting_2,
                          title: AppConfigService.instance.translate(
                            'settings',
                            'Settings',
                          ),
                          onTap: () => _navigate(context, const SettingsScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('feedback'))
                        MenuItemTile(
                          icon: Iconsax.message_question,
                          title: AppConfigService.instance.translate(
                            'feedback',
                            'Submit Feedback',
                          ),
                          onTap: () => _navigateWithFeedbackRefresh(context),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('help_support'))
                        MenuItemTile(
                          icon: Iconsax.info_circle,
                          title: AppConfigService.instance.translate(
                            'help_support',
                            'Help & Support',
                          ),
                          onTap: () => _navigate(context, const SubmitTicketScreen()),
                        ),
                      if (AppConfigService.instance.isFeatureEnabled('collaborations'))
                        MenuItemTile(
                          icon: Iconsax.link,
                          title: AppConfigService.instance.translate(
                            'collaborations',
                            'Collaborations',
                          ),
                          onTap: () =>
                              _navigate(context, const CollaborationsHubScreen(initialTabIndex: 2)),
                        ),
                      MenuItemTile(
                        icon: Iconsax.logout,
                        title: AppConfigService.instance.translate(
                          'logout',
                          'Logout',
                        ),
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
      context.read<CoinBloc>().add(const RefreshCoinsEvent(isSilent: true));
    } catch (_) {}
  }

  void _showLogoutDialog(BuildContext context) {
    DialogUtils.showLogoutDialog(context);
  }
}
