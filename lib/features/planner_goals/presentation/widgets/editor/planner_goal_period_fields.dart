import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../bloc/planner_goal_editor_bloc.dart';
import '../../bloc/planner_goal_editor_event.dart';
import '../../bloc/planner_goal_editor_state.dart';
import 'planner_goal_quick_periods.dart';

/// Start and end date of the goal period.
class PlannerGoalPeriodFields extends StatelessWidget {
  final PlannerGoalEditorState state;

  const PlannerGoalPeriodFields({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final s = state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PlannerGoalQuickPeriods(start: s.periodStart, end: s.periodEnd),
        Row(
          children: [
            Expanded(child: _date(context, s.periodStart, true)),
            const SizedBox(width: 8),
            Expanded(child: _date(context, s.periodEnd, false)),
          ],
        ),
        if (s.showErrors && !s.periodValid)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              'The end date must be after the start date',
              style: AppTypography.bodySmall.copyWith(color: p.danger),
            ),
          ),
      ],
    );
  }

  Widget _date(BuildContext context, DateTime value, bool isStart) {
    final bloc = context.read<PlannerGoalEditorBloc>();
    return PlannerPickerButton(
      icon: Icons.calendar_today_outlined,
      text: PlannerFormatters.date(value, DateTime.now()),
      onTap: () async {
        final now = DateTime.now();
        final d = await AppDatePickerDialog.show(
          context,
          initialDate: value,
          firstDate: DateTime(now.year - 5),
          lastDate: DateTime(now.year + 15),
          title: isStart ? 'Start date' : 'End date',
        );
        if (d == null) return;
        final day = DateTime(d.year, d.month, d.day);
        bloc.add(
          isStart ? GoalPeriodChanged(start: day) : GoalPeriodChanged(end: day),
        );
      },
    );
  }
}
