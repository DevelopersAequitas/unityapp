import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../peers/presentation/widgets/peer_profile/peer_profile_notes_card.dart';
import 'editor/planner_note_body_field.dart';

/// The notes written during the meeting, on the same yellow page as the
/// private note on a peer's profile.
class RecordMeetingNotes extends StatelessWidget {
  const RecordMeetingNotes({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PeerProfileNotesCard.noteBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PeerProfileNotesCard.noteBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.edit_note,
                size: 20,
                color: PeerProfileNotesCard.noteIconColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Notes',
                style: AppTypography.bodyLarge.copyWith(
                  color: PeerProfileNotesCard.noteTextColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const PlannerNoteBodyField(meeting: true),
        ],
      ),
    );
  }
}
