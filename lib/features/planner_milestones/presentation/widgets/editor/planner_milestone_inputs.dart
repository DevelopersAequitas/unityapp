import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../bloc/planner_milestone_editor_bloc.dart';
import '../../bloc/planner_milestone_editor_event.dart';
import '../../bloc/planner_milestone_editor_state.dart';
import 'planner_milestone_date_picker.dart';
import 'planner_milestone_quick_dates.dart';

/// Step 1 of the design: name the checkpoint and choose its target date.
class PlannerMilestoneInputs extends StatelessWidget {
  const PlannerMilestoneInputs({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerMilestoneEditorBloc>();
    return BlocBuilder<PlannerMilestoneEditorBloc, PlannerMilestoneEditorState>(
      buildWhen: (a, b) =>
          a.showErrors != b.showErrors || a.targetDate != b.targetDate,
      builder: (context, s) => Column(
        children: [
          PlannerSectionCard(
            title: 'Milestone',
            icon: Icons.flag_outlined,
            child: TextFormField(
              initialValue: s.title,
              style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
              textCapitalization: TextCapitalization.sentences,
              decoration: plannerInputDecoration(
                p,
                hint: 'For example: Contract signed',
                error: s.showErrors && s.title.trim().isEmpty
                    ? 'Add a name to save'
                    : null,
              ),
              onChanged: (v) => bloc.add(MilestoneTitleChanged(v)),
            ),
          ),
          PlannerSectionCard(
            title: 'Target date',
            icon: Icons.event_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlannerMilestoneQuickDates(
                  date: s.targetDate,
                  onPick: (d) => bloc.add(MilestoneDateChanged(d)),
                ),
                PlannerPickerButton(
                  icon: Icons.calendar_today_outlined,
                  text: s.targetDate == null
                      ? 'Pick a date'
                      : PlannerFormatters.fullDate(s.targetDate!),
                  onTap: () =>
                      PlannerMilestoneDatePicker.pick(context, s.targetDate),
                ),
                if (s.showErrors && s.targetDate == null)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'Choose a target date',
                      style: AppTypography.bodySmall.copyWith(color: p.danger),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
