import 'package:flutter/material.dart';
import '../../../../core/theme/app_color.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../utils/planner_formatters.dart';

class PlannerPriorityDot extends StatelessWidget {
  final PlannerTaskPriority priority;
  final Color idle;

  const PlannerPriorityDot({
    super.key,
    required this.priority,
    required this.idle,
  });

  @override
  Widget build(BuildContext context) {
    final color = switch (priority) {
      PlannerTaskPriority.high => AppColor.error,
      PlannerTaskPriority.medium => AppColor.warning,
      PlannerTaskPriority.low => idle,
    };
    return Semantics(
      label: '${PlannerFormatters.priority(priority)} priority',
      child: Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
      ),
    );
  }
}
