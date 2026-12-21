import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_text_inputs.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_goal_review_bloc.dart';
import '../../utils/planner_goal_formatters.dart';
import '../planner_goal_progress_bar.dart';
import 'planner_goal_adjust_fields.dart';

/// Compare with the target, reflect privately, then keep, adjust or close.
class PlannerGoalReviewForm extends StatelessWidget {
  final PlannerGoalEntity goal;

  const PlannerGoalReviewForm({super.key, required this.goal});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerGoalReviewBloc>();
    void edit(PlannerGoalReviewState Function(PlannerGoalReviewState) f) =>
        bloc.add(PlannerGoalReviewEdited(f));
    return BlocBuilder<PlannerGoalReviewBloc, PlannerGoalReviewState>(
      buildWhen: (a, b) =>
          a.decision != b.decision ||
          a.showErrors != b.showErrors ||
          a.newPeriodEnd != b.newPeriodEnd,
      builder: (context, s) => ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
        children: [
          PlannerSectionCard(
            title: goal.name,
            icon: Icons.flag_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${PlannerGoalFormatters.value(goal, goal.current)} of ${PlannerGoalFormatters.value(goal, goal.target)} · ${PlannerGoalFormatters.percent(goal.progress)}',
                  style: AppTypography.bodyLarge.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                PlannerGoalProgressBar(
                  progress: goal.progress,
                  expected: goal.expectedProgress(DateTime.now()),
                ),
              ],
            ),
          ),
          PlannerSectionCard(
            title: 'Reflection',
            icon: Icons.self_improvement_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const PlannerFieldLabel('What helped me? (private)'),
                _text(
                  p,
                  'What worked this period',
                  (v) => edit((x) => x.copyWith(helped: v)),
                ),
                const PlannerFieldLabel('What blocked me? (private)'),
                _text(
                  p,
                  'The main constraint',
                  (v) => edit((x) => x.copyWith(blocked: v)),
                ),
              ],
            ),
          ),
          PlannerSectionCard(
            title: 'Decision',
            icon: Icons.alt_route_outlined,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlannerChoiceChips<PlannerReviewDecision>(
                  options: PlannerReviewDecision.values,
                  isSelected: (d) => d == s.decision,
                  label: PlannerGoalFormatters.decision,
                  onTap: (d) => edit((x) => x.copyWith(decision: d)),
                ),
                if (s.decision == PlannerReviewDecision.adjust)
                  PlannerGoalAdjustFields(goal: goal, state: s, edit: edit),
                const PlannerFieldLabel('Next action'),
                _text(
                  p,
                  'Add a task or revise a date',
                  (v) => edit((x) => x.copyWith(nextAction: v)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _text(PlannerPalette p, String hint, ValueChanged<String> onChanged) {
    return TextFormField(
      minLines: 2,
      maxLines: 4,
      style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
      textCapitalization: TextCapitalization.sentences,
      decoration: plannerInputDecoration(p, hint: hint),
      onChanged: onChanged,
    );
  }
}
