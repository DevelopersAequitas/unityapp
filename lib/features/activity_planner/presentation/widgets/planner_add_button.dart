import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';
import 'planner_add_actions.dart';

/// The floating Add button of Peers Activity. It stays in the same corner on
/// every tab, and its words say what it will add on the open tab.
class PlannerAddButton extends StatelessWidget {
  const PlannerAddButton({super.key});

  // Today, Tasks, Calendar, Notes, Milestones, Goals.
  static const _labels = [
    'Add',
    'New task',
    'Add',
    'New note',
    'New milestone',
    'New goal',
  ];

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final tabs = DefaultTabController.of(context);
    return AnimatedBuilder(
      animation: tabs.animation!,
      builder: (context, _) => FloatingActionButton.extended(
        onPressed: () => PlannerAddActions.start(context),
        backgroundColor: p.accent,
        foregroundColor: AppColor.white,
        elevation: 2,
        icon: const Icon(Icons.add, size: 24),
        label: Text(
          _labels[tabs.animation!.value.round()],
          style: AppTypography.bodyLarge.copyWith(
            color: AppColor.white,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}
