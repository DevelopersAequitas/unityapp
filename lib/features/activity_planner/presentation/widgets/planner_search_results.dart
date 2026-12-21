import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../bloc/planner_search_cubit.dart';
import 'planner_dashboard_row.dart';
import 'planner_section_header.dart';

/// What a search found, in four short groups. Each row opens its item;
/// [onChanged] is told when an editor saved something.
class PlannerSearchResults extends StatelessWidget {
  final PlannerSearchState state;
  final VoidCallback onChanged;

  const PlannerSearchResults({
    super.key,
    required this.state,
    required this.onChanged,
  });

  Future<void> _open(BuildContext context, String route, Object arg) async {
    final changed = await Navigator.pushNamed(context, route, arguments: arg);
    if (changed == true) onChanged();
  }

  Widget _group(String title, List<Widget> rows) => rows.isEmpty
      ? const SizedBox.shrink()
      : Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PlannerSectionHeader(title: title, count: rows.length),
            PlannerDashboardGroup(children: rows),
          ],
        );

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        _group('TASKS', [
          for (final t in state.tasks)
            PlannerDashboardRow(
              icon: Icons.check_circle_outline,
              title: t.title,
              detail: t.isOpen ? 'Open task' : 'Done',
              onTap: () =>
                  _open(context, AppRoutes.activityPlannerTaskEditor, t),
            ),
        ]),
        _group('NOTES', [
          for (final n in state.notes)
            PlannerDashboardRow(
              icon: Icons.sticky_note_2_outlined,
              title: n.title,
              detail: n.body.trim().isEmpty
                  ? 'No text yet'
                  : n.body.trim().split('\n').first,
              onTap: () =>
                  _open(context, AppRoutes.activityPlannerNoteEditor, n),
            ),
        ]),
        _group('GOALS', [
          for (final g in state.goals)
            PlannerDashboardRow(
              icon: Icons.track_changes_outlined,
              title: g.name,
              detail: g.isOpen ? 'Active goal' : 'Finished',
              onTap: () =>
                  _open(context, AppRoutes.activityPlannerGoalDetail, g),
            ),
        ]),
        _group('MILESTONES', [
          for (final m in state.milestones)
            PlannerDashboardRow(
              icon: Icons.flag_outlined,
              title: m.title,
              detail: m.goalName ?? 'Milestone',
              onTap: () =>
                  _open(context, AppRoutes.activityPlannerMilestoneDetail, m),
            ),
        ]),
      ],
    );
  }
}
