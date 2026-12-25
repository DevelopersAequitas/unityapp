import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// Six icon tabs with a line under the open one. Every name has the same
/// size and the bar scrolls sideways on narrow phones instead of squeezing
/// long names such as Milestones. The open tab shows a filled icon.
class PlannerTabBar extends StatelessWidget {
  const PlannerTabBar({super.key});

  /// The height the app bar sets aside for the tabs.
  static const double height = 56;

  // In the order of PlannerHubTab.
  static const _outline = [
    Icons.track_changes_outlined,
    Icons.today_outlined,
    Icons.check_circle_outline,
    Icons.calendar_month_outlined,
    Icons.sticky_note_2_outlined,
    Icons.flag_outlined,
  ];
  static const _filled = [
    Icons.track_changes,
    Icons.today,
    Icons.check_circle,
    Icons.calendar_month,
    Icons.sticky_note_2,
    Icons.flag,
  ];
  static const _names = [
    'Goals',
    'Today',
    'Tasks',
    'Calendar',
    'Notes',
    'Milestones',
  ];

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final controller = DefaultTabController.of(context);
    // The app bar draws the line under the tabs.
    return ColoredBox(
      color: Theme.of(context).brightness == Brightness.dark
          ? AppColor.darkBackground
          : AppColor.lightBackground,
      child: AnimatedBuilder(
        animation: controller.animation!,
        builder: (context, _) {
          final selected = controller.animation!.value.round();
          return TabBar(
            controller: controller,
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            labelPadding: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            indicatorSize: TabBarIndicatorSize.tab,
            indicatorWeight: 3,
            indicatorColor: p.accent,
            dividerColor: AppColor.transparent,
            overlayColor: WidgetStatePropertyAll(
              p.accent.withValues(alpha: 0.08),
            ),
            tabs: [
              for (var i = 0; i < _names.length; i++)
                Tab(
                  height: height,
                  child: _TabLabel(
                    icon: i == selected ? _filled[i] : _outline[i],
                    name: _names[i],
                    color: i == selected ? p.accent : p.textSecondary,
                    bold: i == selected,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Icon over a one-line name, centred, at one size for every tab.
class _TabLabel extends StatelessWidget {
  final IconData icon;
  final String name;
  final Color color;
  final bool bold;

  const _TabLabel({
    required this.icon,
    required this.name,
    required this.color,
    required this.bold,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon, size: 22, color: color),
        const SizedBox(height: 2),
        Text(
          name,
          maxLines: 1,
          textAlign: TextAlign.center,
          style: AppTypography.bodySmall.copyWith(
            fontWeight: bold ? FontWeight.w500 : FontWeight.w400,
            color: color,
          ),
        ),
      ],
    );
  }
}
