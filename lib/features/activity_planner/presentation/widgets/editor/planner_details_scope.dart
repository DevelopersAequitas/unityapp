import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/planner_task_details.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';

typedef PlannerDetailsBuilder =
    Widget Function(
      BuildContext context,
      PlannerTaskDetails details,
      void Function(PlannerTaskDetails) update,
    );

/// Gives a section the task's details and a way to change them, rebuilding
/// only when the part it cares about changes.
class PlannerDetailsScope extends StatelessWidget {
  final bool Function(PlannerTaskDetails a, PlannerTaskDetails b) changed;
  final PlannerDetailsBuilder builder;

  const PlannerDetailsScope({
    super.key,
    required this.changed,
    required this.builder,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerTaskEditorBloc>();
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => changed(a.details, b.details),
      builder: (context, s) => builder(
        context,
        s.details,
        (d) => bloc.add(PlannerEditorDetailsChanged(d)),
      ),
    );
  }
}
