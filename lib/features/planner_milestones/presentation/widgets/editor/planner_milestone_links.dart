import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_person_source_sheet.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/bloc/planner_link_picker_cubit.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_link_picker_sheet.dart';
import '../../bloc/planner_milestone_editor_bloc.dart';
import '../../bloc/planner_milestone_editor_event.dart';
import '../../bloc/planner_milestone_editor_state.dart';

/// Step 1 continued: link the milestone to a goal and a contact.
class PlannerMilestoneLinks extends StatelessWidget {
  final PlannerLinkLoader goalLoader;

  const PlannerMilestoneLinks({super.key, required this.goalLoader});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PlannerMilestoneEditorBloc>();
    return BlocBuilder<PlannerMilestoneEditorBloc, PlannerMilestoneEditorState>(
      buildWhen: (a, b) => a.goal != b.goal || a.person != b.person,
      builder: (context, s) {
        return PlannerSectionCard(
          title: 'Links',
          icon: Icons.link_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PlannerFieldLabel('Goal'),
              _row(
                PlannerPickerButton(
                  icon: Icons.track_changes_outlined,
                  text: s.goal?.label ?? 'Link a goal (optional)',
                  onTap: () async {
                    final picked = await PlannerLinkPickerSheet.show(
                      context,
                      title: 'Link a goal',
                      emptyMessage:
                          'No goals yet. Create one in the Goals tab.',
                      loader: goalLoader,
                    );
                    if (picked != null) bloc.add(MilestoneGoalChanged(picked));
                  },
                ),
                s.goal != null,
                () => bloc.add(const MilestoneGoalChanged(null)),
              ),
              const PlannerFieldLabel('Contact'),
              _row(
                PlannerPickerButton(
                  icon: Icons.person_outline,
                  text: s.person?.name ?? 'Link a contact (optional)',
                  onTap: () async {
                    final person = await PlannerPersonSourceSheet.pick(context);
                    if (person != null)
                      bloc.add(MilestonePersonChanged(person));
                  },
                ),
                s.person != null,
                () => bloc.add(const MilestonePersonChanged(null)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _row(Widget picker, bool canClear, VoidCallback onClear) {
    return Row(
      children: [
        Expanded(child: picker),
        if (canClear)
          IconButton(
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            tooltip: 'Remove link',
            onPressed: onClear,
            icon: const Icon(Icons.close, size: 20),
          ),
      ],
    );
  }
}
