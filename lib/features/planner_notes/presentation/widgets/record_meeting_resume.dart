import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/responsive_container.dart';
import '../../../activity_planner/presentation/utils/planner_formatters.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/planner_primary_button.dart';
import '../../domain/entities/meeting_draft.dart';

/// Shown when an earlier meeting was never saved. Record Meeting does not
/// reopen it by itself: the member chooses to continue it or to start a new
/// meeting, which deletes the old one.
class RecordMeetingResume extends StatelessWidget {
  final MeetingDraft old;
  final VoidCallback onContinue;
  final VoidCallback onStartNew;

  const RecordMeetingResume({
    super.key,
    required this.old,
    required this.onContinue,
    required this.onStartNew,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final when =
        '${PlannerFormatters.fullDate(old.startedAt)}, '
        '${PlannerFormatters.time(old.startedAt)}';
    final parts = [
      if (old.clips.isNotEmpty)
        old.clips.length == 1
            ? '1 recording'
            : '${old.clips.length} recordings',
      if (old.body.trim().isNotEmpty) 'notes written',
    ].join(' · ');
    return ResponsiveContainer(
      maxWidth: 640,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: p.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.history, size: 24, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You have an unsaved meeting',
                        style: AppTypography.titleMedium.copyWith(
                          color: p.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  old.title,
                  style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
                ),
                const SizedBox(height: 4),
                Text(
                  'Started $when',
                  style: AppTypography.bodySmall.copyWith(
                    color: p.textSecondary,
                  ),
                ),
                if (parts.isNotEmpty)
                  Text(
                    parts,
                    style: AppTypography.bodySmall.copyWith(
                      color: p.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PlannerPrimaryButton(
            label: 'Continue this meeting',
            onPressed: onContinue,
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: OutlinedButton(
              onPressed: onStartNew,
              style: OutlinedButton.styleFrom(
                shape: const StadiumBorder(),
                side: BorderSide(color: p.border),
              ),
              child: Text(
                'Start a new meeting',
                style: AppTypography.bodyLarge.copyWith(color: p.textPrimary),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Starting a new meeting deletes the unsaved one.',
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}
