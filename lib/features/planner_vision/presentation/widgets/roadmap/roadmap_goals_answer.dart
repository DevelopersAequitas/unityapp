import 'package:flutter/material.dart';
import '../../../../../core/theme/app_color.dart';
import '../../../../../core/theme/app_typography.dart';
import '../../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../domain/entities/roadmap_entities.dart';
import '../../../domain/entities/vision_entities.dart';
import 'roadmap_entry_tile.dart';

/// Up to four wishes for the next 12 months.
class RoadmapGoalsAnswer extends StatelessWidget {
  const RoadmapGoalsAnswer({
    super.key,
    required this.roadmap,
    required this.isBusy,
    required this.onPick,
    required this.onDrop,
    required this.onAddWishes,
  });
  final RoadmapEntity roadmap;
  final bool isBusy;
  final ValueChanged<VisionEntryEntity> onPick;
  final ValueChanged<VisionPriorityEntity> onDrop;
  final VoidCallback onAddWishes;

  /// Dropping a goal also drops what was written about it.
  Future<void> _drop(BuildContext context, VisionPriorityEntity goal) async {
    final hasAnswers = goal.sections.keys.any(goal.hasSection);
    if (hasAnswers) {
      final isSure = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          title: const Text('Remove this goal?'),
          content: const Text(
            'Your answers about it, such as why it matters, are removed too.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Keep it'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (isSure != true) return;
    }
    onDrop(goal);
  }

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    if (roadmap.wishes.isEmpty) {
      return Center(
        child: TextButton(
          onPressed: onAddWishes,
          child: const Text('Add your 10-year wishes first'),
        ),
      );
    }
    final isFull = roadmap.priorities.length >= 4;
    return Column(
      children: [
        for (final wish in roadmap.wishes)
          Builder(
            builder: (context) {
              final goal = roadmap.priorityOf(wish.id);
              return Semantics(
                selected: goal != null,
                child: RoadmapEntryTile(
                  text: wish.field('title'),
                  detail: 'Year ${wish.field('year')}',
                  isPicked: goal != null,
                  leading: CircleAvatar(
                    radius: 12,
                    backgroundColor: goal == null ? p.border : p.accent,
                    child: goal == null
                        ? null
                        : Text(
                            '${goal.slot}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColor.white,
                            ),
                          ),
                  ),
                  onTap: isBusy || goal == null && isFull
                      ? null
                      : () =>
                            goal == null ? onPick(wish) : _drop(context, goal),
                ),
              );
            },
          ),
        if (isFull)
          Text(
            'That is four. Tap one to change it.',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
      ],
    );
  }
}
