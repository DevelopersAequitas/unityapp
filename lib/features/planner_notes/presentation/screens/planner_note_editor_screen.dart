import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_surfaces.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/templates/planner_template.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../bloc/planner_note_editor_bloc.dart';
import '../bloc/planner_note_editor_state.dart';
import '../widgets/editor/planner_note_editor_footer.dart';
import '../widgets/editor/planner_note_editor_form.dart';

/// Pops with `true` when the server changed (saved, deleted or a task was
/// created) so callers can refresh.
class PlannerNoteEditorScreen extends StatelessWidget {
  final PlannerNoteEntity? note;
  final PlannerTemplate? template;

  const PlannerNoteEditorScreen({super.key, this.note, this.template});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner.notes;
    return BlocProvider(
      create: (_) => PlannerNoteEditorBloc(
        createNote: deps.createNote,
        updateNote: deps.updateNote,
        deleteNote: deps.deleteNote,
        createTaskFromItem: deps.createTaskFromItem,
        summarizeNote: deps.summarizeNote,
        uploadAttachment: context
            .read<AppDependencies>()
            .planner
            .uploadAttachment,
        initialNote: note,
        template: template,
      ),
      child: _EditorView(isEditing: note != null),
    );
  }
}

class _EditorView extends StatelessWidget {
  final bool isEditing;

  const _EditorView({required this.isEditing});

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PlannerNoteEditorBloc, PlannerNoteEditorState>(
          listenWhen: (a, b) => a.status != b.status,
          listener: (context, s) {
            if (s.status == PlannerNoteEditorStatus.saved ||
                s.status == PlannerNoteEditorStatus.deleted) {
              Navigator.pop(context, true);
            }
          },
        ),
        BlocListener<PlannerNoteEditorBloc, PlannerNoteEditorState>(
          listenWhen: (a, b) => b.infoMessage != null,
          listener: (context, s) =>
              AppSnackBar.showSuccess(context, s.infoMessage!),
        ),
        BlocListener<PlannerNoteEditorBloc, PlannerNoteEditorState>(
          listenWhen: (a, b) => b.errorMessage != null,
          listener: (context, s) =>
              AppSnackBar.showError(context, s.errorMessage!),
        ),
      ],
      child: PopScope<bool>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          Navigator.pop(
            context,
            context.read<PlannerNoteEditorBloc>().state.didChange,
          );
        },
        child: PlannerBackdrop(
          child: Scaffold(
            backgroundColor: AppColor.transparent,
            appBar: AppCommonBar(
              title: isEditing ? 'Edit note' : 'New note',
              showBack: true,
            ),
            body: const ResponsiveContainer(
              maxWidth: 640,
              child: PlannerNoteEditorForm(),
            ),
            floatingActionButton: const PlannerNoteEditorFooter(),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerFloat,
          ),
        ),
      ),
    );
  }
}
