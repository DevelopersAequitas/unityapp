import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../bloc/planner_goal_review_bloc.dart';
import '../editor/planner_goal_number_field.dart';

/// New target, new end date and the reason. The earlier target is kept.
class PlannerGoalAdjustFields extends StatelessWidget {
  final PlannerGoalEntity goal;
  final PlannerGoalReviewState state;
  final void Function(PlannerGoalReviewState Function(PlannerGoalReviewState))
  edit;

  const PlannerGoalAdjustFields({
    super.key,
    required this.goal,
    required this.state,
    required this.edit,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final s = state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PlannerFieldLabel('New target'),
        PlannerGoalNumberField(
          initial: goal.target,
          hint: 'Target',
          onChanged: (v) => edit((x) => x.copyWith(newTarget: v)),
        ),
        const PlannerFieldLabel('New end date'),
        PlannerPickerButton(
          icon: Icons.calendar_today_outlined,
          text: PlannerFormatters.date(
            s.newPeriodEnd ?? goal.periodEnd,
            DateTime.now(),
          ),
          onTap: () async {
            final now = DateTime.now();
            final d = await AppDatePickerDialog.show(
              context,
              initialDate: s.newPeriodEnd ?? goal.periodEnd,
              firstDate: now,
              lastDate: DateTime(now.year + 15),
              title: 'New end date',
            );
            if (d != null) {
              edit(
                (x) =>
                    x.copyWith(newPeriodEnd: DateTime(d.year, d.month, d.day)),
              );
            }
          },
        ),
        const PlannerFieldLabel('Why are you changing the plan? *'),
        TextFormField(
          minLines: 2,
          maxLines: 4,
          style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
          textCapitalization: TextCapitalization.sentences,
          decoration: plannerInputDecoration(
            p,
            hint: 'The reason is saved. The earlier target is kept.',
            error: s.showErrors && !s.adjustValid
                ? 'Add a reason and a new target or date'
                : null,
          ),
          onChanged: (v) => edit((x) => x.copyWith(reason: v)),
        ),
      ],
    );
  }
}
