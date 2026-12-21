import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_field_label.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_picker_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_primary_button.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_sheet_frame.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../../domain/entities/goal_params.dart';
import '../../../domain/entities/planner_goal_entity.dart';
import '../../../domain/entities/planner_goal_enums.dart';
import '../../bloc/planner_check_in_form_cubit.dart';
import '../editor/planner_goal_number_field.dart';
import 'planner_check_in_details.dart';

/// Records progress. Returns the entry to add, or nothing when dismissed.
class PlannerCheckInSheet extends StatelessWidget {
  final PlannerGoalEntity goal;

  const PlannerCheckInSheet({super.key, required this.goal});

  static Future<AddCheckInParams?> show(
    BuildContext context,
    PlannerGoalEntity goal,
  ) {
    return showModalBottomSheet<AddCheckInParams>(
      context: context,
      showDragHandle: true,
      shape: PlannerSheetFrame.shape,
      isScrollControlled: true,
      builder: (_) => BlocProvider(
        create: (_) => PlannerCheckInFormCubit(DateTime.now()),
        child: PlannerCheckInSheet(goal: goal),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<PlannerCheckInFormCubit>();
    final adds =
        goal.targetType == PlannerTargetType.currency ||
        goal.targetType == PlannerTargetType.count ||
        goal.targetType == PlannerTargetType.taskCompletion ||
        goal.targetType == PlannerTargetType.frequency;
    return BlocBuilder<PlannerCheckInFormCubit, PlannerCheckInFormState>(
      builder: (context, s) => PlannerSheetFrame(
        title: 'Check in · ${goal.name}',
        icon: Icons.task_alt_outlined,
        children: [
          PlannerSectionCard(
            title: 'Progress',
            icon: Icons.trending_up,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PlannerFieldLabel(
                  goal.targetType == PlannerTargetType.yesNo
                      ? 'Done? Enter 1 for yes'
                      : adds
                      ? 'Amount to add'
                      : 'Current value',
                ),
                PlannerGoalNumberField(
                  initial: s.value,
                  hint: '0',
                  error: s.showError ? 'Enter a value' : null,
                  onChanged: cubit.valueChanged,
                ),
                const PlannerFieldLabel('Date'),
                PlannerPickerButton(
                  icon: Icons.calendar_today_outlined,
                  text: PlannerFormatters.date(s.date, DateTime.now()),
                  onTap: () => _pickDate(context, cubit, s.date),
                ),
              ],
            ),
          ),
          PlannerCheckInDetails(goal: goal, cubit: cubit),
          PlannerPrimaryButton(
            label: 'Save check-in',
            onPressed: () {
              final params = cubit.submit();
              if (params != null) Navigator.pop(context, params);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate(
    BuildContext context,
    PlannerCheckInFormCubit cubit,
    DateTime current,
  ) async {
    final d = await AppDatePickerDialog.show(
      context,
      initialDate: current,
      firstDate: goal.periodStart,
      lastDate: DateTime.now(),
      title: 'Date',
    );
    if (d != null) cubit.dateChanged(DateTime(d.year, d.month, d.day));
  }
}
