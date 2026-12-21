import 'package:equatable/equatable.dart';
import '../../../activity_planner/domain/entities/planner_task_details.dart';

/// A recorded voice note, already uploaded.
class PlannerVoiceClip extends Equatable {
  final String url;
  final int seconds;

  /// Text made from the recording, once the member asked for it.
  final String? transcript;

  const PlannerVoiceClip({
    required this.url,
    required this.seconds,
    this.transcript,
  });

  PlannerVoiceClip withTranscript(String text) =>
      PlannerVoiceClip(url: url, seconds: seconds, transcript: text);

  @override
  List<Object?> get props => [url, seconds, transcript];
}

/// Everything on a note beyond its subject, text and checklist.
class PlannerNoteExtras extends Equatable {
  final List<String> tags;
  final List<PlannerAttachment> attachments;
  final List<PlannerVoiceClip> voiceClips;

  /// When Peers should remind the member about this note.
  final DateTime? remindAt;

  const PlannerNoteExtras({
    this.tags = const [],
    this.attachments = const [],
    this.voiceClips = const [],
    this.remindAt,
  });

  bool get isEmpty =>
      tags.isEmpty &&
      attachments.isEmpty &&
      voiceClips.isEmpty &&
      remindAt == null;

  PlannerNoteExtras copyWith({
    List<String>? tags,
    List<PlannerAttachment>? attachments,
    List<PlannerVoiceClip>? voiceClips,
    DateTime? Function()? remindAt,
  }) => PlannerNoteExtras(
    tags: tags ?? this.tags,
    attachments: attachments ?? this.attachments,
    voiceClips: voiceClips ?? this.voiceClips,
    remindAt: remindAt != null ? remindAt() : this.remindAt,
  );

  @override
  List<Object?> get props => [tags, attachments, voiceClips, remindAt];
}
