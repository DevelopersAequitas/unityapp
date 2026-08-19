import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/models/profile_model.dart';

import 'home_app_bar/home_app_bar_notification_action.dart';
import 'home_app_bar/home_app_bar_messages_action.dart';
import 'home_app_bar/home_app_bar_profile_action.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/qr/presentation/screens/qr_profile_screen.dart';

import 'package:unity/services/app_config_service.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final UserProfile? profile;
  final VoidCallback? onOpenDrawer;

  const HomeAppBar({super.key, this.profile, this.onOpenDrawer});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final showQr = AppConfigService.instance.isFeatureEnabled('qr_scan') ||
        AppConfigService.instance.isFeatureEnabled('qr_code_modal');
    final showNotifications =
        AppConfigService.instance.isFeatureEnabled('notifications');
    final showMessages =
        AppConfigService.instance.isFeatureEnabled('chat_messaging');

    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, homeState) {
        return SharedAppBar(
          // isTransparent: true,
          elevation: 0,
          useRoundedCorners: false,
          leadingWidth: 80,
          leading: Row(
            children: [
              const SizedBox(width: 8),
              HomeAppBarProfileAction(profile: homeState.profile),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 12.0),
              child: Row(
                children: [
                  if (showQr)
                    IconButton(
                      icon: Icon(
                        Iconsax.scan_barcode,
                        color: AppColor.headingtext,
                      ),
                      onPressed: () {
                        if (homeState.profile == null) return;
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => QrProfileScreen(
                              userId: homeState.profile!.id,
                              userName: homeState.profile!.fullName,
                              userAvatar: homeState.profile!.avatar,
                              referralCode: homeState.profile!.referralCode,
                            ),
                          ),
                        );
                      },
                    ),

                  if (showNotifications)
                    HomeAppBarNotificationAction(state: homeState),
                  if (showMessages)
                    HomeAppBarMessagesAction(state: homeState),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
