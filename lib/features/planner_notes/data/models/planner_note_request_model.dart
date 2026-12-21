import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/save_planner_note_params.dart';

/// Builds the request body for creating or editing a note.
class PlannerNoteRequestModel {
  const PlannerNoteRequestModel._();

  static Map<String, dynamic> toJson(SavePlannerNoteParams p) {
    return {
      'title': p.title.trim(),
      'template': p.template == PlannerNoteTemplate.meeting
          ? 'meeting'
          : 'general',
      'body': p.body,
      'is_pinned': p.isPinned,
      'person_ids': p.personIds,
      'external_people': [
        for (final e in p.externalPeople)
          {'name': e.name, 'phone': e.phone, 'company': e.company},
      ],
      'tags': [for (final t in p.extras.tags) t.trim()],
      'attachments': [
        for (final a in p.extras.attachments) {'url': a.url, 'name': a.name},
      ],
      'voice_clips': [
        for (final v in p.extras.voiceClips)
          {
            'url': v.url,
            'duration_seconds': v.seconds,
            if (v.transcript != null) 'transcript': v.transcript,
          },
      ],
      'remind_at': p.extras.remindAt?.toUtc().toIso8601String(),
      'action_items': [
        for (final item in p.actionItems)
          if (item.text.trim().isNotEmpty)
            {
              if (item.isSaved) 'id': item.id,
              'text': item.text.trim(),
              'is_done': item.isDone,
            },
      ],
    };
  }
}
