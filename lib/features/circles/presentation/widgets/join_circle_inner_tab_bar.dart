import 'package:flutter/material.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';

class JoinCircleInnerTabBar extends StatelessWidget {
  final TabController tabController;
  final double Function(double) scaleFor;
  final double horizontalPadding;
  final String userMainCategory;

  const JoinCircleInnerTabBar({
    super.key,
    required this.tabController,
    required this.scaleFor,
    required this.horizontalPadding,
    required this.userMainCategory,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1.0,
          ),
        ),
      ),
      child: TabBar(
        controller: tabController,
        indicatorColor: AppColor.primary,
        indicatorWeight: 3,
        indicatorSize: TabBarIndicatorSize.tab, // Line occupies the whole space of the tab segment
        labelColor: AppColor.primary,
        unselectedLabelColor: const Color(0xFF64748B),
        labelStyle: AppTypography.label.copyWith(
          fontWeight: FontWeight.bold,
          fontSize: scaleFor(13),
        ),
        unselectedLabelStyle: AppTypography.label.copyWith(
          fontWeight: FontWeight.w600,
          fontSize: scaleFor(13),
        ),
        tabs: [
          Tab(
            height: scaleFor(48),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.business_center_outlined, size: scaleFor(15)),
                SizedBox(width: scaleFor(6)),
                Text(userMainCategory.isNotEmpty ? userMainCategory : 'Industry Specific'),
              ],
            ),
          ),
          Tab(
            height: scaleFor(48),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.interests_outlined, size: scaleFor(15)),
                SizedBox(width: scaleFor(6)),
                const Text('Interest Specific'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
