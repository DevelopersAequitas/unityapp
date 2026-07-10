import 'package:flutter/material.dart';
import 'package:unity/shared_widgets/shared_app_bar.dart';
import 'package:unity/theme/color/app_color.dart';
import 'package:unity/theme/typography/app_typography.dart';
import 'incompleted_collaborations_screen.dart';
import 'find_build_collaborations_screen.dart';
import 'collaboration_history_screen.dart';

class CollaborationsHubScreen extends StatefulWidget {
  final int initialTabIndex;
  const CollaborationsHubScreen({super.key, this.initialTabIndex = 0});

  @override
  State<CollaborationsHubScreen> createState() => _CollaborationsHubScreenState();
}

class _CollaborationsHubScreenState extends State<CollaborationsHubScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 3,
      vsync: this,
      initialIndex: widget.initialTabIndex,
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: AppColor.screenGradient,
      ),
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: SharedAppBar(
          titleText: 'Collaborations',
          isTransparent: true,
          useRoundedCorners: false,
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(48),
            child: TabBar(
              controller: _tabController,
              indicatorColor: AppColor.primary,
              indicatorWeight: 3,
              labelColor: AppColor.primary,
              unselectedLabelColor: Colors.grey.shade600,
              labelStyle: AppTypography.bodyMedium.bold,
              unselectedLabelStyle: AppTypography.bodyMedium,
              tabs: const [
                Tab(text: 'Opportunities'),
                Tab(text: 'Add Ask'),
                Tab(text: 'My History'),
              ],
            ),
          ),
        ),
        body: TabBarView(
          controller: _tabController,
          children: const [
            IncompletedCollaborationsScreen(showAppBar: false),
            FindBuildCollaborationsScreen(showAppBar: false),
            CollaborationHistoryScreen(showAppBar: false),
          ],
        ),
      ),
    );
  }
}
