import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_palette.dart';
import 'planner_field_label.dart';
import 'planner_person_source_sheet.dart';

class PlannerPeopleSection extends StatelessWidget {
  const PlannerPeopleSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.people != b.people,
      builder: (context, s) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const PlannerFieldLabel('People'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final person in s.people)
                  InputChip(
                    label: Text(
                      person.name,
                      style: AppTypography.bodySmall.copyWith(
                        color: p.textPrimary,
                      ),
                    ),
                    backgroundColor: p.surface,
                    side: BorderSide(color: p.border),
                    shape: const StadiumBorder(),
                    onDeleted: () => context.read<PlannerTaskEditorBloc>().add(
                      PlannerEditorPersonRemoved(person.key),
                    ),
                  ),
                ActionChip(
                  avatar: Icon(Icons.add, size: 20, color: p.accent),
                  label: Text(
                    'Link a person',
                    style: AppTypography.bodySmall.copyWith(color: p.accent),
                  ),
                  backgroundColor: p.surface,
                  side: BorderSide(color: p.border),
                  shape: const StadiumBorder(),
                  onPressed: () => _addPerson(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Linking is private. No one is invited or notified.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ],
        );
      },
    );
  }

  Future<void> _addPerson(BuildContext context) async {
    final bloc = context.read<PlannerTaskEditorBloc>();
    final person = await PlannerPersonSourceSheet.pick(context);
    if (person != null) bloc.add(PlannerEditorPersonAdded(person));
  }
}
