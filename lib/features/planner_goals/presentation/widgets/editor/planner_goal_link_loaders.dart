import 'package:unity_app/features/activity_planner/presentation/bloc/planner_link_picker_cubit.dart';

/// Where each kind of supporting work is loaded from.
class PlannerGoalLinkLoaders {
  final PlannerLinkLoader tasks;
  final PlannerLinkLoader notes;
  final PlannerLinkLoader milestones;

  const PlannerGoalLinkLoaders({
    required this.tasks,
    required this.notes,
    required this.milestones,
  });
}
