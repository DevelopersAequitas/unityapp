import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';

import 'package:unity_app/features/activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../../domain/entities/planner_milestone_entity.dart';
import '../../bloc/planner_milestone_detail_bloc.dart';
import '../../bloc/planner_milestone_detail_event.dart';
import 'planner_achieve_sheet.dart';

/// Bottom actions. When the date has passed, rescheduling is offered next to
/// the one primary action.
class PlannerMilestoneActions extends StatelessWidget {
  final PlannerMilestoneEntity milestone;
  final bool isBusy;

  const PlannerMilestoneActions({
    super.key,
    required this.milestone,
    required this.isBusy,
  });

  @override
  Widget build(BuildContext context) {
    if (milestone.isAchieved) return const SizedBox.shrink();
    final p = PlannerPalette.of(context);
    final overdue = milestone.isOverdue(DateTime.now());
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
              label: 'Mark achieved',
              isLoading: isBusy,
              onPressed: () => PlannerAchieveSheet.show(context),
            ),
            if (overdue)
              TextButton(
                onPressed: isBusy ? null : () => _reschedule(context),
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                ),
                child: Text(
                  'The date passed. Reschedule',
                  style: AppTypography.bodyLarge.copyWith(color: p.accent),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _reschedule(BuildContext context) async {
    final bloc = context.read<PlannerMilestoneDetailBloc>();
    final now = DateTime.now();
    final d = await AppDatePickerDialog.show(
      context,
      initialDate: now,
      firstDate: now,
      lastDate: DateTime(now.year + 20),
      title: 'New target date',
      helpText: 'The original date is kept in the history.',
    );
    if (d != null)
      bloc.add(MilestoneRescheduled(DateTime(d.year, d.month, d.day)));
  }
}
