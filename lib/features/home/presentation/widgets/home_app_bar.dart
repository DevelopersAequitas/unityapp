import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/models/profile_model.dart';

// Sub-widgets
import 'home_app_bar/home_app_bar_leading.dart';
import 'home_app_bar/home_app_bar_impact_action.dart';
import 'home_app_bar/home_app_bar_coins_action.dart';
import 'home_app_bar/home_app_bar_notification_action.dart';
import 'home_app_bar/home_app_bar_messages_action.dart';
import 'home_app_bar/home_app_bar_profile_action.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/features/qr/presentation/screens/qr_profile_screen.dart';

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final UserProfile? profile;
  final VoidCallback? onOpenDrawer;

  const HomeAppBar({super.key, this.profile, this.onOpenDrawer});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<HomeBloc, HomeState>(
      builder: (context, homeState) {
        return SharedAppBar(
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
                  IconButton(
                    icon: const Icon(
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

                  HomeAppBarNotificationAction(state: homeState),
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
