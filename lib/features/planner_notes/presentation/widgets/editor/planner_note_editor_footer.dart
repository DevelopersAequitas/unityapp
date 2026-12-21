import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../../activity_planner/presentation/widgets/planner_floating_save.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_event.dart';
import '../../bloc/planner_note_editor_state.dart';

/// Floating save button for the note editor.
class PlannerNoteEditorFooter extends StatelessWidget {
  const PlannerNoteEditorFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.status != b.status || a.isUploading != b.isUploading,
      builder: (context, s) => PlannerFloatingSave(
        label: s.isEditing ? 'Save changes' : 'Save note',
        isLoading: s.status == PlannerNoteEditorStatus.saving,
        onPressed: () {
          if (s.isUploading) return;
          if (!OfflineGuard.check(context, actionName: 'save notes')) return;
          context.read<PlannerNoteEditorBloc>().add(
            const PlannerNoteSubmitted(),
          );
        },
      ),
    );
  }

  static Future<void> confirmDelete(BuildContext context) async {
    if (!OfflineGuard.check(context, actionName: 'delete notes')) return;
    final bloc = context.read<PlannerNoteEditorBloc>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete this note?'),
        content: const Text('Tasks created from it are kept.'),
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
    if (confirmed == true) bloc.add(const PlannerNoteDeleteRequested());
  }
}
