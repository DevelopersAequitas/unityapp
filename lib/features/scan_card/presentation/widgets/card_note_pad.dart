import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../peers/presentation/widgets/peer_profile/peer_profile_notes_card.dart';

/// The private note on a saved card, in the same yellow note colours as the
/// private note on a peer's profile. Only the member sees it.
class CardNotePad extends StatelessWidget {
  final TextEditingController controller;
  final bool isBusy;
  final VoidCallback onSave;

  const CardNotePad({
    super.key,
    required this.controller,
    required this.onSave,
    this.isBusy = false,
  });

  @override
  Widget build(BuildContext context) {
    const ink = PeerProfileNotesCard.noteTextColor;
    final hint = PeerProfileNotesCard.noteIconColor.withValues(alpha: 0.7);
    return Container(
      margin: const EdgeInsets.only(top: 16, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: PeerProfileNotesCard.noteBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: PeerProfileNotesCard.noteBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sticky_note_2_outlined,
                size: 16,
                color: PeerProfileNotesCard.noteIconColor,
              ),
              const SizedBox(width: 8),
              Text(
                'Private note',
                style: AppTypography.bodySmall.copyWith(
                  color: ink,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Only visible to you',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelSmall.copyWith(color: hint),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            minLines: 3,
            maxLines: 6,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: PeerProfileNotesCard.noteIconColor,
            style: AppTypography.bodyLarge.copyWith(color: ink),
            decoration: InputDecoration(
              isDense: true,
              border: InputBorder.none,
              hintText: 'Where you met, what to follow up',
              hintStyle: AppTypography.bodyLarge.copyWith(color: hint),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: isBusy ? null : onSave,
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              icon: const Icon(
                Icons.check_rounded,
                size: 20,
                color: PeerProfileNotesCard.noteIconColor,
              ),
              label: Text(
                'Save note',
                style: AppTypography.bodyLarge.copyWith(
                  color: PeerProfileNotesCard.noteIconColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
