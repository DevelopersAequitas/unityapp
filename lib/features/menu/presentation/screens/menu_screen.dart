import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/invite_share_helper.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../../../auth/presentation/bloc/auth_event.dart';
import '../../../auth/presentation/bloc/auth_state.dart';
import '../../../group_meetings/presentation/screens/group_meetings_screen.dart';
import '../../../p2p_meetings/presentation/screens/p2p_meetings_screen.dart';
import '../../../profile/presentation/bloc/profile_bloc.dart';
import '../../../profile/presentation/bloc/profile_state.dart';
import '../bloc/menu_bloc.dart';
import '../bloc/menu_event.dart';
import '../bloc/menu_state.dart';
import '../widgets/menu_header_card.dart';
import '../widgets/menu_item_tile.dart';
import '../widgets/menu_section_card.dart';
import '../widgets/menu_social_section.dart';
import '../widgets/menu_logout_dialog.dart';
import '../../../highlights/presentation/screens/welcome_creative_template_screen.dart';
import 'activity_summary_screen.dart';
import 'blocked_users_screen.dart';
import 'circulars_screen.dart';
import 'event_gallery_screen.dart';
import 'feedback_screen.dart';
import 'invoice_list_screen.dart';
import 'settings_screen.dart';
import '../../../support/presentation/screens/help_support_screen.dart';
import 'tutorials_screen.dart';
import '../../../profile/presentation/widgets/profile_app_version_tile.dart';

class MenuScreen extends StatefulWidget {
  const MenuScreen({super.key});

  @override
  State<MenuScreen> createState() => _MenuScreenState();
}

class _MenuScreenState extends State<MenuScreen> {
  @override
  void initState() {
    super.initState();
    context.read<MenuBloc>().add(const MenuFetchSummaryRequested());
  }

  void _navigateTo(Widget screen) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }

  Future<void> _handleLogout() async {
    final confirmed = await MenuLogoutDialog.show(context);
    if (confirmed == true && mounted) {
      final auth = context.read<AuthBloc>();
      final navigator = Navigator.of(context);
      final signedOut = auth.stream.firstWhere(
        (state) => state is AuthUnauthenticated,
      );
      auth.add(const AuthLogoutRequested());
      await signedOut;
      if (navigator.mounted) {
        navigator.pushNamedAndRemoveUntil(AppRoutes.welcome, (_) => false);
      }
    }
  }

  void _shareApp() {
    final profile = context.read<ProfileBloc>().state.profile;
    final code = InviteShareHelper.resolveReferralCode(profile: profile);
    final link = InviteShareHelper.getReferralUrl(
      code,
      fallbackId: profile?.id,
    );
    InviteShareHelper.shareInvite(
      code: code,
      referralUrl: link,
      displayName: profile?.displayName,
      isOwn: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColor.lightScaffoldBg,
      appBar: AppBar(
        title: Text(
          'Menu',
          style: AppTypography.titleMedium.copyWith(
            fontWeight: FontWeight.w500,
            color: AppColor.lightTextPrimary,
          ),
        ),
        backgroundColor: AppColor.lightSurface,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            size: 18,
            color: AppColor.lightTextPrimary,
          ),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
      ),
      body: BlocBuilder<MenuBloc, MenuState>(
        builder: (context, menuState) {
          final s = menuState.summary;
          return RefreshIndicator(
            onRefresh: () async => context.read<MenuBloc>().add(
              const MenuRefreshSummaryRequested(),
            ),
            color: AppColor.primaryBlue,
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // BlocBuilder<ProfileBloc, ProfileState>(
                //   builder: (context, profileState) =>
                //       MenuHeaderCard(profile: profileState.profile),
                // ),
                // const SizedBox(height: 24),
                MenuSectionCard(
                  title: 'COMMUNITY & EVENTS',
                  children: [
                    MenuItemTile(
                      icon: Icons.bolt_rounded,
                      svgAssetName: 'speed_networking_2d',
                      title: 'Speed Networking',
                      iconColor: const Color(0xFF6366F1),
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.speedNetworkingLobby,
                      ),
                    ),
                    MenuItemTile(
                      icon: Icons.palette_outlined,
                      svgAssetName: 'welcome_creative_2d',
                      title: 'Welcome Creative',
                      iconColor: AppColor.primaryBlue,
                      onTap: () =>
                          _navigateTo(const WelcomeCreativeTemplateScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.campaign_outlined,
                      svgAssetName: 'circulars_2d',
                      title: 'Circulars & Notices',
                      iconColor: AppColor.primaryBlue,
                      badgeCount: s.unreadCircularsCount,
                      onTap: () => _navigateTo(const CircularsScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.photo_library_outlined,
                      svgAssetName: 'gallery_2d',
                      title: 'Event Gallery',
                      iconColor: AppColor.primaryPink,
                      onTap: () => _navigateTo(const EventGalleryScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.school_outlined,
                      svgAssetName: 'become_mentor_2d',
                      title: 'Tutorials & Guides',
                      iconColor: AppColor.primaryPink,
                      onTap: () => _navigateTo(const TutorialsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                MenuSectionCard(
                  title: 'ACTIVITIES & BILLING',
                  children: [
                    MenuItemTile(
                      icon: Icons.calendar_today_outlined,
                      svgAssetName: 'p2p_meeting_2d',
                      title: 'Schedule Meeting',
                      iconColor: AppColor.primaryBlue,
                      badgeCount: s.meetingRequestsCount,
                      onTap: () => _navigateTo(
                        const P2pMeetingsScreen(
                          initialTabIndex: 1,
                          autoOpenScheduleSheet: true,
                        ),
                      ),
                    ),
                    MenuItemTile(
                      icon: Icons.table_restaurant_outlined,
                      title: 'Group Meeting',
                      subtitle: 'Meet several Peers together',
                      iconColor: AppColor.primaryBlue,
                      onTap: () => _navigateTo(const GroupMeetingsScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.contact_page_outlined,
                      svgAssetName: 'peers_qr_2d',
                      title: 'Scan Card',
                      subtitle: 'Share your card, save others',
                      iconColor: AppColor.primaryPink,
                      onTap: () =>
                          Navigator.pushNamed(context, AppRoutes.scanCard),
                    ),
                    MenuItemTile(
                      icon: Icons.analytics_outlined,
                      svgAssetName: 'activity_summary_2d',
                      title: 'Activity Summary',
                      iconColor: AppColor.primaryPink,
                      onTap: () => _navigateTo(const ActivitySummaryScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.receipt_outlined,
                      svgAssetName: 'invoices_2d',
                      title: 'Invoices & Receipts',
                      iconColor: AppColor.primaryBlue,
                      onTap: () => _navigateTo(const InvoiceListScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.storefront_outlined,
                      svgAssetName: 'brand_partner_2d',
                      title: 'Brand Partner',
                      iconColor: AppColor.primaryPink,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.brandPartnerApplications,
                      ),
                    ),
                    MenuItemTile(
                      icon: Icons.person_off_outlined,
                      svgAssetName: 'blocked_users_2d',
                      title: 'Blocked Users',
                      iconColor: AppColor.lightTextSecondary,
                      onTap: () => _navigateTo(const BlockedUsersScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.unpublished_outlined,
                      svgAssetName: 'deactivated_posts_2d',
                      title: 'Deactivated Posts',
                      iconColor: AppColor.error,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.deactivatedPosts,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                MenuSectionCard(
                  title: 'APP & PREFERENCES',
                  children: [
                    MenuItemTile(
                      icon: Icons.share_outlined,
                      svgAssetName: 'share_app_2d',
                      title: 'Share App',
                      iconColor: AppColor.primaryBlue,
                      onTap: _shareApp,
                    ),
                    MenuItemTile(
                      icon: Icons.settings_outlined,
                      svgAssetName: 'settings_2d',
                      title: 'Settings',
                      iconColor: AppColor.lightTextSecondary,
                      onTap: () => _navigateTo(const SettingsScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.rate_review_outlined,
                      svgAssetName: 'submit_feedback_2d',
                      title: 'Submit Feedback',
                      iconColor: AppColor.primaryPink,
                      onTap: () => _navigateTo(const FeedbackScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.help_outline_rounded,
                      svgAssetName: 'help_support_2d',
                      title: 'Help & Support',
                      iconColor: AppColor.primaryBlue,
                      onTap: () => _navigateTo(const HelpSupportScreen()),
                    ),
                    MenuItemTile(
                      icon: Icons.logout_rounded,
                      title: 'Logout',
                      iconColor: AppColor.error,
                      textColor: AppColor.error,
                      onTap: _handleLogout,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const ProfileAppVersionTile(),
                const SizedBox(height: 32),
                const MenuSocialSection(),
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),
    );
  }
}
