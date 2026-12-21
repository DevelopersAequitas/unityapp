import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_add_field.dart';
import '../../bloc/planner_milestone_detail_bloc.dart';
import '../../bloc/planner_milestone_detail_event.dart';

/// Adds a prep task. The field clears itself once the task count changes.
class PlannerMilestoneTaskAddField extends StatelessWidget {
  final bool enabled;
  final int taskCount;

  const PlannerMilestoneTaskAddField({
    super.key,
    required this.enabled,
    required this.taskCount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: IgnorePointer(
        ignoring: !enabled,
        child: PlannerAddField(
          hint: 'Add a task and press done',
          resetKey: 'ms-task-$taskCount',
          onSubmit: (v) => context.read<PlannerMilestoneDetailBloc>().add(
            MilestoneTaskAdded(v),
          ),
        ),
      ),
    );
  }
}
