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

class HomeAppBar extends StatelessWidget implements PreferredSizeWidget {
  final UserProfile? profile;
  final VoidCallback? onOpenDrawer;

  const HomeAppBar({super.key, this.profile, this.onOpenDrawer});

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight + 20);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, homeState) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: SharedAppBar( 
              backgroundColor: AppColor.background,
              leading: HomeAppBarLeading(
                state: homeState,
                onOpenDrawer: onOpenDrawer,
              ),
              actions: [
                HomeAppBarImpactAction(state: homeState),
                const HomeAppBarCoinsAction(),
                HomeAppBarNotificationAction(state: homeState),
                HomeAppBarMessagesAction(state: homeState),
                HomeAppBarProfileAction(profile: homeState.profile),
              ],
            ),
          );
        },
      ),
    );
  }
}
