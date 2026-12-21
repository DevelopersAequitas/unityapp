import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_add_field.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_field_label.dart';
import '../../../domain/entities/planner_note_extras.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_extras_events.dart';

class PlannerNoteTagsField extends StatelessWidget {
  final PlannerNoteExtras extras;

  const PlannerNoteTagsField({super.key, required this.extras});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerNoteEditorBloc>();
    final x = extras;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PlannerFieldLabel('Tags'),
        if (x.tags.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in x.tags)
                  InputChip(
                    label: Text(t, style: AppTypography.bodySmall),
                    backgroundColor: p.surface,
                    side: BorderSide(color: p.border),
                    shape: const StadiumBorder(),
                    onDeleted: () => bloc.add(
                      PlannerNoteExtrasChanged(
                        x.copyWith(tags: x.tags.where((e) => e != t).toList()),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        PlannerAddField(
          hint: 'Add a tag and press done',
          resetKey: 'tag-${x.tags.length}',
          onSubmit: (v) {
            if (x.tags.contains(v)) return;
            bloc.add(
              PlannerNoteExtrasChanged(x.copyWith(tags: [...x.tags, v])),
            );
          },
        ),
      ],
    );
  }
}
