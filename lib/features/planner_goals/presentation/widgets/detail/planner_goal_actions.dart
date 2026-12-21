import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../bloc/planner_goal_detail_bloc.dart';
import '../../bloc/planner_goal_detail_event.dart';
import 'planner_check_in_sheet.dart';

/// One primary action: add a check-in. Review and achieve sit beside it.
class PlannerGoalActions extends StatelessWidget {
  final PlannerGoalEntity goal;
  final bool isBusy;
  final VoidCallback onReview;
  final VoidCallback onAchieve;

  const PlannerGoalActions({
    super.key,
    required this.goal,
    required this.isBusy,
    required this.onReview,
    required this.onAchieve,
  });

  @override
  Widget build(BuildContext context) {
    if (!goal.isOpen) return const SizedBox.shrink();
    final p = PlannerPalette.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PlannerPrimaryButton(
              label: 'Add check-in',
              isLoading: isBusy,
              onPressed: () async {
                if (!OfflineGuard.check(context, actionName: 'add check-ins'))
                  return;
                final bloc = context.read<PlannerGoalDetailBloc>();
                final params = await PlannerCheckInSheet.show(context, goal);
                if (params != null) bloc.add(GoalCheckInAdded(params));
              },
            ),
            Row(
              children: [
                Expanded(child: _text(p, 'Review', onReview)),
                Expanded(child: _text(p, 'Mark achieved', onAchieve)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _text(PlannerPalette p, String label, VoidCallback onTap) =>
      TextButton(
        onPressed: isBusy ? null : onTap,
        style: TextButton.styleFrom(minimumSize: const Size.fromHeight(44)),
        child: Text(
          label,
          style: AppTypography.bodyLarge.copyWith(color: p.accent),
        ),
      );
}
