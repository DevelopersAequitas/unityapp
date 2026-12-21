import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/widgets/app_common_bar.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../bloc/planner_task_editor_bloc.dart';
import '../bloc/planner_task_editor_state.dart';
import '../templates/planner_template.dart';
import '../utils/planner_surfaces.dart';
import '../widgets/editor/planner_editor_footer.dart';
import '../widgets/editor/planner_editor_form.dart';

/// Pops with `true` when a task was saved or deleted so callers can refresh.
class PlannerTaskEditorScreen extends StatelessWidget {
  final PlannerTaskEntity? task;
  final PlannerTemplate? template;

  const PlannerTaskEditorScreen({super.key, this.task, this.template});

  @override
  Widget build(BuildContext context) {
    final deps = context.read<AppDependencies>().planner;
    return BlocProvider(
      create: (_) => PlannerTaskEditorBloc(
        createTask: deps.createTask,
        updateTask: deps.updateTask,
        deleteTask: deps.deleteTask,
        uploadAttachment: deps.uploadAttachment,
        initialTask: task,
        template: template,
      ),
      child: _EditorView(isEditing: task != null),
    );
  }
}

class _EditorView extends StatelessWidget {
  final bool isEditing;

  const _EditorView({required this.isEditing});

  @override
  Widget build(BuildContext context) {
    return BlocListener<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == PlannerEditorStatus.saved ||
            state.status == PlannerEditorStatus.deleted) {
          Navigator.pop(context, true);
        } else if (state.status == PlannerEditorStatus.failure) {
          AppSnackBar.showError(context, state.errorMessage ?? 'Try again');
        }
      },
      child: PlannerBackdrop(
        child: Scaffold(
          backgroundColor: AppColor.transparent,
          appBar: AppCommonBar(
            title: isEditing ? 'Edit task' : 'New task',
            showBack: true,
          ),
          body: const ResponsiveContainer(
            maxWidth: 640,
            child: PlannerEditorForm(),
          ),
          floatingActionButton: const PlannerEditorFooter(),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
        ),
      ),
    );
  }
}
