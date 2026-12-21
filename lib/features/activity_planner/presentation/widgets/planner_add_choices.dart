import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../utils/planner_palette.dart';

/// What the member can add from the Add button.
enum PlannerAddKind { task, note, meeting, record, goal, milestone }

/// Six big, plain choices in two rows of three: an icon over one word.
class PlannerAddChoices extends StatelessWidget {
  final ValueChanged<PlannerAddKind> onPick;

  const PlannerAddChoices({super.key, required this.onPick});

  static const _items = <(PlannerAddKind, IconData, String)>[
    (PlannerAddKind.task, Icons.check_circle_outline, 'Task'),
    (PlannerAddKind.note, Icons.sticky_note_2_outlined, 'Note'),
    (PlannerAddKind.meeting, Icons.event_available_outlined, 'Meeting'),
    (PlannerAddKind.record, Icons.mic_none_outlined, 'Record'),
    (PlannerAddKind.goal, Icons.track_changes_outlined, 'Goal'),
    (PlannerAddKind.milestone, Icons.flag_outlined, 'Milestone'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 1.5,
      children: [
        for (final (kind, icon, label) in _items)
          Material(
            color: p.subtle,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onPick(kind),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 24, color: p.accent),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    maxLines: 1,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
