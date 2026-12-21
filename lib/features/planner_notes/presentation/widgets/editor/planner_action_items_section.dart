import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_note_action_events.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_state.dart';
import 'planner_action_item_row.dart';

class PlannerActionItemsSection extends StatelessWidget {
  const PlannerActionItemsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.actionItems != b.actionItems ||
          a.creatingTaskFor != b.creatingTaskFor,
      builder: (context, s) {
        final hasUnsaved = s.actionItems.any((i) => !i.isSaved);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final item in s.actionItems)
              PlannerActionItemRow(
                key: ValueKey('row_${item.id}'),
                item: item,
                isCreatingTask: s.creatingTaskFor == item.id,
              ),
            TextButton.icon(
              onPressed: () => context.read<PlannerNoteEditorBloc>().add(
                const PlannerActionItemAdded(),
              ),
              style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
              icon: Icon(Icons.add, size: 20, color: p.accent),
              label: Text(
                'Add action item',
                style: AppTypography.bodyLarge.copyWith(color: p.accent),
              ),
            ),
            if (hasUnsaved)
              Text(
                'Save the note to turn new items into tasks.',
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
          ],
        );
      },
    );
  }
}
