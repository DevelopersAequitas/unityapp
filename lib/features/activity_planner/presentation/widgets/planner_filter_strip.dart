import 'package:flutter/material.dart';
import '../../domain/entities/planner_task_page_entity.dart';
import 'planner_compact_chips.dart';

class PlannerFilterStrip extends StatelessWidget {
  final PlannerTaskFilter selected;
  final ValueChanged<PlannerTaskFilter> onSelected;

  const PlannerFilterStrip({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  static const _labels = {
    PlannerTaskFilter.open: 'Open',
    PlannerTaskFilter.completed: 'Completed',
    PlannerTaskFilter.all: 'All',
  };

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: PlannerCompactChips<PlannerTaskFilter>(
        options: PlannerTaskFilter.values,
        isSelected: (f) => f == selected,
        label: (f) => _labels[f] ?? '',
        onTap: onSelected,
      ),
    );
  }
}
