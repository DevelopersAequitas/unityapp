import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import '../../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../../domain/entities/planner_note_entity.dart';
import '../../bloc/planner_note_editor_bloc.dart';
import '../../bloc/planner_note_editor_event.dart';
import '../../bloc/planner_note_editor_state.dart';
import 'planner_action_items_section.dart';
import 'planner_note_details_card.dart';
import 'planner_note_genie_card.dart';
import 'planner_note_mode_toggle.dart';
import 'planner_note_paper.dart';
import 'planner_note_people_section.dart';
import 'planner_note_voice_section.dart';
import 'planner_note_editor_footer.dart';

/// Write or record on top, then the checklist, then the details.
class PlannerNoteEditorForm extends StatelessWidget {
  const PlannerNoteEditorForm({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
      children: const [
        _TemplateRow(),
        SizedBox(height: 12),
        PlannerNoteModeToggle(),
        SizedBox(height: 16),
        PlannerNotePaper(),
        SizedBox(height: 8),
        PlannerNoteGenieCard(),
        SizedBox(height: 16),
        PlannerNoteVoiceSection(),
        PlannerSectionCard(
          title: 'Action items',
          icon: Icons.checklist_outlined,
          child: PlannerActionItemsSection(),
        ),
        PlannerNoteDetailsCard(),
        PlannerSectionCard(
          title: 'Linked people',
          icon: Icons.people_outline,
          child: PlannerNotePeopleSection(),
        ),
        _PinAndDelete(),
      ],
    );
  }
}

class _TemplateRow extends StatelessWidget {
  const _TemplateRow();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) => a.template != b.template,
      builder: (context, s) => PlannerChoiceChips<PlannerNoteTemplate>(
        options: PlannerNoteTemplate.values,
        isSelected: (t) => t == s.template,
        label: (t) =>
            t == PlannerNoteTemplate.meeting ? 'Meeting minutes' : 'General',
        onTap: (t) => context.read<PlannerNoteEditorBloc>().add(
          PlannerNoteTemplateChanged(t),
        ),
      ),
    );
  }
}

class _PinAndDelete extends StatelessWidget {
  const _PinAndDelete();

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerNoteEditorBloc, PlannerNoteEditorState>(
      buildWhen: (a, b) =>
          a.isPinned != b.isPinned || a.isEditing != b.isEditing,
      builder: (context, s) => Column(
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: s.isPinned,
            onChanged: (_) => context.read<PlannerNoteEditorBloc>().add(
              const PlannerNotePinToggled(),
            ),
            title: Text(
              'Pin to top',
              style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
            ),
            subtitle: Text(
              'Notes are private. Only you can see them.',
              style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
            ),
          ),
          if (s.isEditing)
            TextButton(
              onPressed: () => PlannerNoteEditorFooter.confirmDelete(context),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                'Delete note',
                style: AppTypography.bodyLarge.copyWith(color: p.danger),
              ),
            ),
        ],
      ),
    );
  }
}
