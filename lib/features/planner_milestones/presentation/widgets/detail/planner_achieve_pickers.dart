import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../../../../../core/widgets/app_date_picker_dialog.dart';
import '../../bloc/planner_milestone_achieve_events.dart';
import '../../bloc/planner_milestone_detail_bloc.dart';

/// The date and proof pickers of the achieve sheet.
class PlannerAchievePickers {
  const PlannerAchievePickers._();

  static Future<void> date(
    BuildContext context,
    PlannerMilestoneDetailBloc bloc,
    DateTime current,
  ) async {
    final now = DateTime.now();
    final d = await AppDatePickerDialog.show(
      context,
      initialDate: current,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      title: 'Actual date',
    );
    if (d != null) {
      bloc.add(MilestoneAchieveDateChanged(DateTime(d.year, d.month, d.day)));
    }
  }

  static Future<void> proof(PlannerMilestoneDetailBloc bloc) async {
    final f = await FilePicker.pickFile();
    final path = f?.path;
    if (f != null && path != null) {
      bloc.add(MilestoneEvidencePicked(path, f.name));
    }
  }
}
