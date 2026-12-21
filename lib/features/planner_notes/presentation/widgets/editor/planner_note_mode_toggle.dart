import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_state.dart';
import '../../bloc/planner_note_extras_events.dart';

/// Two ways to make a note: write it, or record it.
class PlannerNoteModeToggle extends StatelessWidget {
  const PlannerNoteModeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) => a.mode != b.mode,
      builder: (context, s) => PlannerChoiceChips<PlannerNoteInputMode>(
        options: PlannerNoteInputMode.values,
        isSelected: (m) => m == s.mode,
        label: (m) => m == PlannerNoteInputMode.write ? 'Write' : 'Record',
        onTap: (m) => context.read<PlannerNoteEditorBloc>().add(
          PlannerNoteModeChanged(m),
        ),
      ),
    );
  }
}
