import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../activity_planner/presentation/utils/planner_formatters.dart';
import '../../../activity_planner/presentation/utils/planner_palette.dart';
import '../../../activity_planner/presentation/widgets/editor/planner_section_card.dart';
import '../bloc/planner_note_editor_bloc.dart';
import '../bloc/planner_note_editor_event.dart';
import 'editor/planner_note_people_section.dart';

/// Who and when: the title (already written, free to change), the time it
/// started, and the people in the meeting.
class RecordMeetingHeader extends StatelessWidget {
  final String title;
  final DateTime startedAt;

  const RecordMeetingHeader({
    super.key,
    required this.title,
    required this.startedAt,
  });

  @override
  Widget build(BuildContext context) {
    final p = PlannerPalette.of(context);
    final when =
        '${PlannerFormatters.fullDate(startedAt)}, '
        '${PlannerFormatters.time(startedAt)}';
    return PlannerSectionCard(
      title: 'Meeting',
      icon: Icons.event_note_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextFormField(
            initialValue: title,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (v) => context.read<PlannerNoteEditorBloc>().add(
              PlannerNoteTitleChanged(v),
            ),
            style: AppTypography.bodyMedium.copyWith(color: p.textPrimary),
            decoration: InputDecoration(
              labelText: 'Title',
              labelStyle: AppTypography.bodyLarge.copyWith(
                color: p.textSecondary,
              ),
              filled: true,
              fillColor: p.subtle,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Icon(Icons.calendar_month_outlined, size: 24, color: p.accent),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      when,
                      style: AppTypography.bodyLarge.copyWith(
                        color: p.textPrimary,
                      ),
                    ),
                    Text(
                      'Set automatically when you start',
                      style: AppTypography.bodySmall.copyWith(
                        color: p.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Attendees',
            style: AppTypography.labelSmall.copyWith(color: p.textSecondary),
          ),
          const SizedBox(height: 8),
          const PlannerNotePeopleSection(),
          const SizedBox(height: 8),
          Text(
            'You can tag people now or after the recording ends.',
            style: AppTypography.bodySmall.copyWith(color: p.textSecondary),
          ),
        ],
      ),
    );
  }
}
