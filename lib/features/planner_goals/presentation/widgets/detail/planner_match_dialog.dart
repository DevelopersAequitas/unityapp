import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/planner_check_in_entity.dart';
import '../../bloc/planner_goal_detail_bloc.dart';
import '../../bloc/planner_goal_detail_event.dart';

/// Hybrid goals: a manual entry that looks like a Peers deal. The owner
/// confirms the match so one deal contributes only once.
class PlannerMatchDialog {
  const PlannerMatchDialog._();

  static Future<void> show(
    BuildContext context,
    PlannerPossibleMatch match,
  ) async {
    final bloc = context.read<PlannerGoalDetailBloc>();
    final link = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Similar Peers deal found'),
        content: Text(
          '${match.label}\n\nLink your entry to this deal so it counts once?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Keep separate'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Link to deal'),
          ),
        ],
      ),
    );
    bloc.add(GoalMatchResolved(link: link == true));
  }
}
