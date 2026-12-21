import 'package:flutter/material.dart';
import '../../../../../core/voice/voice_clip_player.dart';
import '../../../domain/entities/planner_note_extras.dart';

/// One saved recording with its player and a remove button.
class PlannerNoteClipRow extends StatelessWidget {
  final PlannerVoiceClip clip;
  final VoidCallback onRemove;

  const PlannerNoteClipRow({
    super.key,
    required this.clip,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return VoiceClipPlayer(
      source: clip.url,
      seconds: clip.seconds,
      onRemove: onRemove,
    );
  }
}
