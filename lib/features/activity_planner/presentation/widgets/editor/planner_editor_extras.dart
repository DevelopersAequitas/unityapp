import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_task_editor_bloc.dart';
import '../../bloc/planner_task_editor_event.dart';
import '../../bloc/planner_task_editor_state.dart';
import '../../utils/planner_palette.dart';
import 'planner_attachments_section.dart';
import 'planner_editor_footer.dart';
import 'planner_links_tags_section.dart';
import 'planner_people_section.dart';
import 'planner_related_section.dart';
import 'planner_reminder_section.dart';
import 'planner_repeat_section.dart';
import 'planner_section_card.dart';
import 'planner_subtasks_section.dart';

class PlannerMoreDetails extends StatelessWidget {
  const PlannerMoreDetails({super.key});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerTaskEditorBloc>();
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.showDetails != b.showDetails,
      builder: (context, s) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (s.showDetails)
            const PlannerSectionCard(
              title: 'More details',
              icon: Icons.tune_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PlannerRepeatSection(),
                  PlannerReminderSection(),
                  PlannerSubtasksSection(),
                  PlannerAttachmentsSection(),
                  PlannerLinksTagsSection(),
                  PlannerRelatedSection(),
                  PlannerPeopleSection(),
                ],
              ),
            ),
          TextButton.icon(
            onPressed: () => bloc.add(const PlannerEditorDetailsToggled()),
            style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
            icon: Icon(
              s.showDetails ? Icons.expand_less : Icons.expand_more,
              size: 24,
              color: p.accent,
            ),
            label: Text(
              s.showDetails ? 'Fewer details' : 'More details',
              style: AppTypography.bodyLarge.copyWith(color: p.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class PlannerDeleteButton extends StatelessWidget {
  const PlannerDeleteButton({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return BlocBuilder<PlannerTaskEditorBloc, PlannerTaskEditorState>(
      buildWhen: (a, b) => a.isEditing != b.isEditing,
      builder: (context, s) => s.isEditing
          ? TextButton(
              onPressed: () => PlannerEditorFooter.confirmDelete(context),
              style: TextButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
              child: Text(
                'Delete task',
                style: AppTypography.bodyLarge.copyWith(color: p.danger),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
