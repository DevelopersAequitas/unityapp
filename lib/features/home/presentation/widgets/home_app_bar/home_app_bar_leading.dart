import 'package:flutter/material.dart';
import 'package:iconsax/iconsax.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/features/home/presentation/bloc/home_state.dart';
import 'package:unity/screen/main_layout_screen.dart';

class HomeAppBarLeading extends StatelessWidget {
  final HomeState state;
  final VoidCallback? onOpenDrawer;

  const HomeAppBarLeading({
    super.key,
    required this.state,
    this.onOpenDrawer,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          icon: const Icon(
            Iconsax.menu_1,
            color: AppColor.headingtext,
          ),
          onPressed: onOpenDrawer ??
              () => context.findAncestorStateOfType<MainLayoutScreenState>()?.openDrawer(),
        ),
        if (state.meetingRequestsCount > 0)
          Positioned(
            right: 10,
            top: 4,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: const BoxDecoration(
                color: Colors.red,
                shape: BoxShape.circle,
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                state.meetingRequestsCount > 99 ? '9+' : state.meetingRequestsCount.toString(),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }
}
