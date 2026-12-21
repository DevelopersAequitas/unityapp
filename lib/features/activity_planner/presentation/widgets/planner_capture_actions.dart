import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/app_snack_bar.dart';
import '../../../../core/widgets/offline_prompt_dialog.dart';
import '../../../planner_goals/presentation/bloc/planner_goal_seed.dart';
import '../../../planner_goals/presentation/screens/planner_goal_editor_screen.dart';
import '../../../planner_milestones/presentation/screens/planner_milestone_editor_screen.dart';
import '../capture/planner_capture_models.dart';
import '../templates/planner_template.dart';
import 'planner_capture_sheet.dart';

/// Opens Quick capture from anywhere, then finishes what it started: a saved
/// item refreshes the caller, a goal or milestone opens its editor.
class PlannerCaptureActions {
  const PlannerCaptureActions._();

  /// Returns true when something was saved or created.
  static Future<bool> open(
    BuildContext context, {
    PlannerCaptureType? start,
    String initialText = '',
    PlannerCaptureOptions options = PlannerCaptureOptions.none,
    required VoidCallback onChanged,
  }) async {
    if (!OfflineGuard.check(context, actionName: 'capture')) return false;
    final out = await PlannerCaptureSheet.show(
      context,
      start: start,
      initialText: initialText,
      options: options,
    );
    if (out == null || !context.mounted) return false;
    if (out.saved) {
      AppSnackBar.showSuccess(context, _saved(out.type));
      onChanged();
      return true;
    }
    final changed = await Navigator.pushNamed(
      context,
      out.type == PlannerCaptureType.goal
          ? AppRoutes.activityPlannerGoalEditor
          : AppRoutes.activityPlannerMilestoneEditor,
      arguments: out.type == PlannerCaptureType.goal
          ? PlannerGoalEditorArgs(seed: PlannerGoalSeed(name: out.title))
          : PlannerMilestoneEditorArgs(template: _milestone(out)),
    );
    if (changed == true) onChanged();
    return changed == true;
  }

  static String _saved(PlannerCaptureType t) => switch (t) {
    PlannerCaptureType.note => 'Note saved',
    PlannerCaptureType.reminder => 'Reminder set',
    _ => 'Task added',
  };

  /// The typed date, if any, as days from today. With none, the editor asks.
  static PlannerTemplate _milestone(PlannerCaptureOutcome out) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final when = out.when;
    final days = when == null
        ? 0
        : DateTime(when.year, when.month, when.day).difference(today).inDays;
    return PlannerTemplate(
      kind: PlannerTemplateKind.milestone,
      title: out.title,
      hint: '',
      icon: Icons.flag_outlined,
      inDays: days,
      hasDate: when != null,
      reminders: out.reminderDays,
    );
  }
}
