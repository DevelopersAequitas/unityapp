import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../bloc/planner_milestone_editor_bloc.dart';
import '../../bloc/planner_milestone_editor_event.dart';
import '../../bloc/planner_milestone_editor_state.dart';

/// Floating save button for the milestone editor.
class PlannerMilestoneEditorFooter extends StatelessWidget {
  const PlannerMilestoneEditorFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerMilestoneEditorBloc, PlannerMilestoneEditorState>(
      buildWhen: (a, b) => a.status != b.status,
      builder: (context, s) => PlannerFloatingSave(
        label: s.isEditing ? 'Save changes' : 'Add milestone',
        isLoading: s.status == PlannerMilestoneEditorStatus.saving,
        onPressed: () {
          if (!OfflineGuard.check(context, actionName: 'save milestones')) {
            return;
          }
          context.read<PlannerMilestoneEditorBloc>().add(
            const MilestoneSubmitted(),
          );
        },
      ),
    );
  }

  static Future<void> confirmDelete(BuildContext context) async {
    if (!OfflineGuard.check(context, actionName: 'delete milestones')) return;
    final bloc = context.read<PlannerMilestoneEditorBloc>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this milestone?'),
        content: const Text('Linked tasks are kept.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) bloc.add(const MilestoneDeleteRequested());
  }
}
