import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/bloc/home_bloc.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/features/home/presentation/bloc/home_event.dart';
import 'package:unity/features/notifications/presentation/screens/notification_screen.dart';

class HomeAppBarNotificationAction extends StatelessWidget {
  final HomeState state;

  const HomeAppBarNotificationAction({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          tooltip: 'Notifications',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
          icon: const Icon(
            Iconsax.notification,
            color: AppColor.headingtext,
          ),
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const NotificationScreen(),
              ),
            );
            if (!context.mounted) return;
            context.read<HomeBloc>().add(const FetchHomeStats(silent: true));
          },
        ),
        if (state.unreadNotificationsCount > 0)
          Positioned(
            right: 4,
            top: 4,
            child: Container(
              alignment: Alignment.center,
              padding: EdgeInsets.zero,
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                state.unreadNotificationsCount > 99 ? '99+' : state.unreadNotificationsCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                  height: 1.1,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
