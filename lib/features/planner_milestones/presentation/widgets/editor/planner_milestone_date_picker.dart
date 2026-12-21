import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../bloc/planner_milestone_editor_bloc.dart';
import '../../bloc/planner_milestone_editor_event.dart';

class PlannerMilestoneDatePicker {
  const PlannerMilestoneDatePicker._();

  static Future<void> pick(BuildContext context, DateTime? current) async {
    final bloc = context.read<PlannerMilestoneEditorBloc>();
    final now = DateTime.now();
    final picked = await AppDatePickerDialog.show(
      context,
      initialDate: current ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 20),
      title: 'Target date',
    );
    if (picked != null) {
      bloc.add(
        MilestoneDateChanged(DateTime(picked.year, picked.month, picked.day)),
      );
    }
  }
}
