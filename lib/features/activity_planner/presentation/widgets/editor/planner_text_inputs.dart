import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_palette.dart';
import 'planner_field_label.dart';

InputDecoration plannerInputDecoration(
  PlannerPalette p, {
  required String hint,
  String? error,
}) {
  OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    hintText: hint,
    errorText: error,
    filled: true,
    fillColor: p.surface,
    hintStyle: AppTypography.bodyMedium.copyWith(color: p.textDisabled),
    contentPadding: const EdgeInsets.all(16),
    enabledBorder: border(p.border, 1),
    focusedBorder: border(p.accent, 1.5),
    errorBorder: border(p.danger, 1),
    focusedErrorBorder: border(p.danger, 1.5),
  );
}

class PlannerTextInputs extends StatelessWidget {
  const PlannerTextInputs({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerTaskEditorBloc>();
    final style = AppTypography.bodyMedium.copyWith(color: p.textPrimary);
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.showTitleError != b.showTitleError,
      builder: (context, state) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlannerFieldLabel('Title *'),
            TextFormField(
              initialValue: state.title,
              style: style,
              textCapitalization: TextCapitalization.sentences,
              decoration: plannerInputDecoration(
                p,
                hint: 'What needs to be done?',
                error: state.showTitleError ? 'Add a title to save' : null,
              ),
              onChanged: (v) => bloc.add(PlannerEditorTitleChanged(v)),
            ),
            const PlannerFieldLabel('Description'),
            TextFormField(
              initialValue: state.description,
              style: style,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: plannerInputDecoration(p, hint: 'Add detail'),
              onChanged: (v) => bloc.add(PlannerEditorDescriptionChanged(v)),
            ),
          ],
        );
      },
    );
  }
}
