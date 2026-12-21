import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../planner_floating_save.dart';

/// The one primary action, floating over the form so it stays in reach.
/// It rides above the keyboard and carries a soft shadow from the theme.
class PlannerEditorFooter extends StatelessWidget {
  const PlannerEditorFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.status != b.status || a.isEditing != b.isEditing,
      builder: (context, s) => PlannerFloatingSave(
        label: s.isEditing ? 'Save changes' : 'Save task',
        isLoading: s.status == PlannerEditorStatus.saving,
        onPressed: () => _save(context),
      ),
    );
  }

  void _save(BuildContext context) {
    if (!OfflineGuard.check(context, actionName: 'save tasks')) return;
    context.read<PlannerTaskEditorBloc>().add(const PlannerEditorSubmitted());
  }

  static Future<void> confirmDelete(BuildContext context) async {
    if (!OfflineGuard.check(context, actionName: 'delete tasks')) return;
    final bloc = context.read<PlannerTaskEditorBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this task?'),
        content: const Text('This cannot be undone.'),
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
    if (confirmed == true) bloc.add(const PlannerEditorDeleteRequested());
  }
}
