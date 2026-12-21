import 'package:flutter/material.dart';
import '../../domain/entities/planner_task_entity.dart';

/// What the member can do to a task without opening it.
class PlannerTaskActions {
  final ValueChanged<PlannerTaskStatus> onStatus;
  final VoidCallback onSnooze;
  final void Function(DateTime dueAt, bool isAllDay) onReschedule;
  final VoidCallback? onDelete;

  const PlannerTaskActions({
    required this.onStatus,
    required this.onSnooze,
    required this.onReschedule,
    this.onDelete,
  });
}
