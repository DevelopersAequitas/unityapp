import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_goal_review_bloc.dart';
import '../../utils/planner_goal_formatters.dart';

/// Audience of an achievement, with the optional share switch and preview.
class PlannerAudienceCard extends StatelessWidget {
  final PlannerGoalEntity goal;
  final PlannerGoalReviewState state;
  final PlannerGoalReviewBloc bloc;

  const PlannerAudienceCard({
    super.key,
    required this.goal,
    required this.state,
    required this.bloc,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final s = state;
    final sharing = s.share && s.audience != PlannerAudience.self;
    return PlannerSectionCard(
      title: 'Who can see it?',
      icon: Icons.visibility_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PlannerChoiceChips<PlannerAudience>(
            options: PlannerAudience.values,
            isSelected: (a) => a == s.audience,
            label: PlannerGoalFormatters.audience,
            onTap: (a) => bloc.add(
              PlannerGoalReviewEdited(
                (x) => x.copyWith(
                  audience: a,
                  share: a == PlannerAudience.self ? false : x.share,
                ),
              ),
            ),
          ),
          if (s.audience != PlannerAudience.self)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: s.share,
              onChanged: (v) => bloc.add(
                PlannerGoalReviewEdited((x) => x.copyWith(share: v)),
              ),
              title: Text(
                'Share with ${PlannerGoalFormatters.audience(s.audience).toLowerCase()}',
                style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
              ),
              subtitle: Text(
                sharing
                    ? 'Preview: "I reached my goal: ${goal.name}."'
                    : 'Optional',
                style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
              ),
            ),
        ],
      ),
    );
  }
}
