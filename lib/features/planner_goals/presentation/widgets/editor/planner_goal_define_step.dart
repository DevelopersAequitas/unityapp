import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';
import '../../utils/planner_goal_formatters.dart';
import 'planner_goal_number_field.dart';
import 'planner_goal_period_fields.dart';

/// Step 2: name, measure, starting value, target, period and owner.
class PlannerGoalDefineStep extends StatelessWidget {
  const PlannerGoalDefineStep({super.key});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerGoalEditorBloc>();
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) =>
          a.targetType != b.targetType ||
          a.showErrors != b.showErrors ||
          a.preset != b.preset,
      builder: (context, s) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          children: [
            PlannerSectionCard(
              title: 'Goal',
              icon: Icons.track_changes_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PlannerFieldLabel('Name *'),
                  TextFormField(
                    initialValue: s.name,
                    style: AppTypography.bodyMedium.copyWith(
                      color: p.textPrimary,
                    ),
                    textCapitalization: TextCapitalization.sentences,
                    decoration: plannerInputDecoration(
                      p,
                      hint: 'For example: Q1 business received',
                      error: s.showErrors && !s.nameValid ? 'Add a name' : null,
                    ),
                    onChanged: (v) => bloc.add(GoalNameChanged(v)),
                  ),
                  const PlannerFieldLabel('Measure'),
                  if (s.preset?.key == 'custom')
                    PlannerChoiceChips<PlannerTargetType>(
                      options: PlannerTargetType.values,
                      isSelected: (t) => t == s.targetType,
                      label: PlannerGoalFormatters.type,
                      onTap: (t) => bloc.add(GoalTypeChanged(t)),
                    )
                  else
                    Text(
                      '${s.preset?.label ?? ''} · ${PlannerGoalFormatters.type(s.targetType)}',
                      style: AppTypography.bodyMedium.copyWith(
                        color: p.textPrimary,
                      ),
                    ),
                ],
              ),
            ),
            if (s.needsNumbers)
              PlannerSectionCard(
                title: 'Target',
                icon: Icons.flag_outlined,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    PlannerFieldLabel(
                      s.targetType == PlannerTargetType.reduction
                          ? 'Starting amount'
                          : 'Starting value',
                    ),
                    PlannerGoalNumberField(
                      initial: s.baseline,
                      hint: '0',
                      onChanged: (v) => bloc.add(GoalBaselineChanged(v ?? 0)),
                    ),
                    PlannerFieldLabel(
                      s.targetType == PlannerTargetType.frequency
                          ? 'Target per week *'
                          : 'Target *',
                    ),
                    PlannerGoalNumberField(
                      initial: s.target,
                      hint: 'Target',
                      error: s.showErrors && !s.numbersValid
                          ? 'Enter a target different from the starting value'
                          : null,
                      onChanged: (v) => bloc.add(GoalTargetChanged(v)),
                    ),
                  ],
                ),
              ),
            PlannerSectionCard(
              title: 'Period',
              icon: Icons.event_outlined,
              child: PlannerGoalPeriodFields(state: s),
            ),
            PlannerSectionCard(
              title: 'Owner and visibility',
              icon: Icons.lock_outline,
              child: Text(
                'You · Private. Only you can see this goal.',
                style: AppTypography.bodyLarge.copyWith(color: p.textSecondary),
              ),
            ),
          ],
        );
      },
    );
  }
}
