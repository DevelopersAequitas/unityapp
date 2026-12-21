import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/services/app_navigation_service.dart';
import '../../../../core/theme/app_color.dart';
import 'home_scan_card_icon.dart';
import 'home_tool_tile.dart';

/// Four shortcuts under the coin and life impact cards: Scan Card, Record
/// Meeting, the To-do list (which opens Peers Activity) and Near Me. Titles only.
class HomeToolsSection extends StatelessWidget {
  const HomeToolsSection({super.key});

  @override
  Widget build(BuildContext context) {
    void open(String route) => Navigator.of(context).pushNamed(route);
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: HomeToolTile(
              customIcon: const HomeScanCardIcon(
                size: 22,
                color: AppColor.primaryBlue,
              ),
              title: 'Scan Card',
              tint: AppColor.primaryBlue,
              onTap: () => open(AppRoutes.scanCard),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: HomeToolTile(
              icon: Icons.mic_none_outlined,
              title: 'Record Meeting',
              tint: AppColor.primaryPink,
              onTap: () => open(AppRoutes.recordMeeting),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: HomeToolTile(
              icon: Icons.checklist_outlined,
              title: 'To-do list',
              tint: AppColor.secondaryBlue,
              onTap: () => open(AppRoutes.activityPlanner),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: HomeToolTile(
              icon: Icons.near_me_outlined,
              title: 'Near Me',
              tint: AppColor.success,
              onTap: () => AppNavigationService.instance.openNearMe(
                Navigator.of(context),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
