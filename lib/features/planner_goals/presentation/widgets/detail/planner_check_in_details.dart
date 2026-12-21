import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_check_in_form_cubit.dart';

/// Optional reference and note of a check-in.
class PlannerCheckInDetails extends StatelessWidget {
  final PlannerGoalEntity goal;
  final PlannerCheckInFormCubit cubit;

  const PlannerCheckInDetails({
    super.key,
    required this.goal,
    required this.cubit,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final style = AppTypography.bodyLarge.copyWith(color: p.textPrimary);
    return PlannerSectionCard(
      title: 'Details',
      icon: Icons.notes_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (goal.tracking != PlannerTrackingMode.manual) ...[
            const PlannerFieldLabel('Reference, such as a deal ID'),
            TextFormField(
              style: style,
              decoration: plannerInputDecoration(p, hint: 'D-104'),
              onChanged: cubit.referenceChanged,
            ),
          ],
          const PlannerFieldLabel('Note'),
          TextFormField(
            style: style,
            textCapitalization: TextCapitalization.sentences,
            decoration: plannerInputDecoration(p, hint: 'What happened?'),
            onChanged: cubit.noteChanged,
          ),
        ],
      ),
    );
  }
}
