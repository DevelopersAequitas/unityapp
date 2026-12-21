import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_person_source_sheet.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_event.dart';
import '../../bloc/planner_note_editor_state.dart';

class PlannerNotePeopleSection extends StatelessWidget {
  const PlannerNotePeopleSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) => a.people != b.people,
      builder: (context, s) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
                    onDeleted: () => context.read<PlannerNoteEditorBloc>().add(
                      PlannerNotePersonRemoved(person.key),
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
                  onPressed: () => _add(context),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Future<void> _add(BuildContext context) async {
    final bloc = context.read<PlannerNoteEditorBloc>();
    final person = await PlannerPersonSourceSheet.pick(context);
    if (person != null) bloc.add(PlannerNotePersonAdded(person));
  }
}
