import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_choice_chips.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';
import '../../utils/planner_goal_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import 'planner_goal_checkin_section.dart';
import 'planner_goal_link_loaders.dart';
import 'planner_goal_links_section.dart';

/// Step 3: how progress will be recorded, what counts, and the check-in.
class PlannerGoalTrackStep extends StatelessWidget {
  final PlannerGoalLinkLoaders loaders;

  const PlannerGoalTrackStep({super.key, required this.loaders});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final bloc = context.read<PlannerGoalEditorBloc>();
    return BlocBuilder<PlannerGoalEditorBloc, PlannerGoalEditorState>(
      buildWhen: (a, b) => a.tracking != b.tracking || a.source != b.source,
      builder: (context, s) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
          children: [
            PlannerSectionCard(
              title: 'Tracking',
              icon: Icons.insights_outlined,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const PlannerFieldLabel('Mode'),
                  PlannerChoiceChips<PlannerTrackingMode>(
                    options: PlannerTrackingMode.values,
                    isSelected: (m) => m == s.tracking,
                    label: PlannerGoalFormatters.tracking,
                    onTap: (m) => bloc.add(GoalTrackingChanged(m)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _modeHelp(s.tracking),
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
                  if (s.tracking != PlannerTrackingMode.manual) ...[
                    const PlannerFieldLabel('Source'),
                    PlannerChoiceChips<PlannerGoalSource>(
                      options: PlannerGoalSource.values
                          .where((x) => x != PlannerGoalSource.none)
                          .toList(),
                      isSelected: (x) => x == s.source,
                      label: PlannerGoalFormatters.source,
                      onTap: (x) => bloc.add(GoalSourceChanged(x)),
                    ),
                    const PlannerFieldLabel('Count only'),
                    Text(
                      'Eligible records in this period. Each deal or referral counts once.',
                      style: AppTypography.bodyLarge.copyWith(
                        color: p.textPrimary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            PlannerSectionCard(
              title: 'Supporting work',
              icon: Icons.link_outlined,
              child: PlannerGoalLinksSection(loaders: loaders),
            ),
            const PlannerSectionCard(
              title: 'Check-in',
              icon: Icons.notifications_none_outlined,
              child: PlannerGoalCheckInSection(),
            ),
          ],
        );
      },
    );
  }

  String _modeHelp(PlannerTrackingMode m) {
    switch (m) {
      case PlannerTrackingMode.manual:
        return 'You add each check-in yourself.';
      case PlannerTrackingMode.automatic:
        return 'Peers counts eligible records for you.';
      case PlannerTrackingMode.hybrid:
        return 'Peers counts records and you can add others. A match is checked so nothing counts twice.';
    }
  }
}
