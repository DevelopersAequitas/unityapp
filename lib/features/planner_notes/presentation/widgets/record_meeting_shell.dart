import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/utils/planner_surfaces.dart';
import 'record_meeting_recorded.dart';

/// Record Meeting with two tabs under the app bar: Record, for a new meeting,
/// and Recorded, for the ones saved before. The recording bar belongs to the
/// Record tab only.
class RecordMeetingShell extends StatelessWidget {
  final List<Widget> actions;
  final Widget record;
  final Widget? bottomBar;

  const RecordMeetingShell({
    super.key,
    required this.record,
    this.actions = const [],
    this.bottomBar,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return DefaultTabController(
      length: 2,
      child: Builder(
        builder: (context) {
          final tabs = DefaultTabController.of(context);
          return PlannerBackdrop(
            child: Scaffold(
              backgroundColor: AppColor.transparent,
              appBar: AppCommonBar(
                title: 'Record Meeting',
                showBack: true,
                actions: actions,
                bottom: TabBar(
                  indicatorColor: p.accent,
                  labelColor: p.accent,
                  unselectedLabelColor: p.textSecondary,
                  labelStyle: AppTypography.bodyLarge,
                  dividerColor: AppColor.transparent,
                  tabs: const [
                    Tab(text: 'Record'),
                    Tab(text: 'Recorded'),
                  ],
                ),
              ),
              bottomNavigationBar: bottomBar == null
                  ? null
                  : ListenableBuilder(
                      listenable: tabs,
                      builder: (context, _) => tabs.index == 0
                          ? bottomBar!
                          : const SizedBox.shrink(),
                    ),
              body: TabBarView(
                children: [
                  record,
                  // Built only while open, so it is fresh each time.
                  ListenableBuilder(
                    listenable: tabs,
                    builder: (context, _) => tabs.index == 1
                        ? const RecordMeetingRecorded()
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
