import 'package:flutter/material.dart';
import '../../../../core/router/app_router.dart';
import '../../domain/services/planner_reminder_scheduler.dart';
import 'planner_hub_tab.dart';

/// What a planner notification points at. Reminders from the phone and pushes
/// from the server carry the same fields, so both land here.
class PlannerLaunchTarget {
  final PlannerReminderKind kind;
  final String id;

  const PlannerLaunchTarget(this.kind, this.id);

  /// The hub tab that holds this kind of item.
  int get tabIndex {
    switch (kind) {
      case PlannerReminderKind.task:
        return PlannerHubTab.today.index;
      case PlannerReminderKind.note:
        return PlannerHubTab.notes.index;
      case PlannerReminderKind.milestone:
        return PlannerHubTab.milestones.index;
    }
  }

  static PlannerLaunchTarget? fromPayload(Map<String, dynamic> data) {
    final type = (data['type'] ?? data['notification_type'] ?? '').toString();
    for (final kind in PlannerReminderKind.values) {
      if (type != 'planner_${kind.name}_reminder') continue;
      final id = (data['${kind.name}_id'] ?? data['planner_id'] ?? '')
          .toString();
      return PlannerLaunchTarget(kind, id);
    }
    return null;
  }

  /// Opens the planner on the right tab and, for a task, its editor.
  static bool open(BuildContext context, Map<String, dynamic> data) {
    final target = fromPayload(data);
    if (target == null) return false;
    Navigator.of(
      context,
    ).pushNamed(AppRoutes.activityPlanner, arguments: target);
    return true;
  }
}
