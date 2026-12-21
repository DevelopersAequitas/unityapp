import 'package:flutter/material.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_formatters.dart';
import 'package:unity_app/features/activity_planner/presentation/utils/planner_palette.dart';
import 'package:unity_app/features/activity_planner/presentation/widgets/planner_side_bar_card.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/planner_note_entity.dart';

/// Note card: rounded 16 with a 4px side bar, accent when the note is pinned.
class PlannerNoteTile extends StatelessWidget {
  final PlannerNoteEntity note;
  final VoidCallback onTap;

  const PlannerNoteTile({super.key, required this.note, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    return PlannerSideBarCard(
      accent: note.isPinned ? p.accent : p.textDisabled,
      onTap: onTap,
      child: _content(p),
    );
  }

  Widget _content(PlannerPalette p) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                note.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.bodyLarge.copyWith(
                  fontWeight: FontWeight.w500,
                  color: p.textPrimary,
                ),
              ),
            ),
            if (note.isPinned)
              Icon(Icons.push_pin_outlined, size: 20, color: p.accent),
          ],
        ),
        if (note.body.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            note.body.trim().split('\n').first,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        ],
        const SizedBox(height: 4),
        Text(
          _meta(DateTime.now()),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTypography.bodySmall.copyWith(color: p.textDisabled),
        ),
      ],
    );
  }

  String _meta(DateTime now) {
    final updated = note.updatedAt;
    final open = note.openActionItems;
    return [
      if (updated != null) PlannerFormatters.date(updated, now),
      if (open > 0) '$open open ${open == 1 ? 'item' : 'items'}',
      if (note.people.isNotEmpty) note.people.map((e) => e.name).join(', '),
    ].join(' · ');
  }
}
