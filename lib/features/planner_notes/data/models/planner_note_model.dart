import '../../../activity_planner/data/models/planner_person_model.dart';
import '../../domain/entities/planner_action_item_entity.dart';
import '../../../activity_planner/data/models/planner_json.dart';
import '../../../activity_planner/domain/entities/planner_task_details.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/planner_note_extras.dart';

class PlannerNoteModel {
  final String id;
  final String title;
  final String template;
  final String body;
  final bool isPinned;
  final List<PlannerPersonModel> people;
  final List<Map<String, dynamic>> actionItems;
  final DateTime? updatedAt;
  final Map<String, dynamic> raw;

  const PlannerNoteModel({
    required this.id,
    required this.title,
    this.template = 'general',
    this.body = '',
    this.isPinned = false,
    this.people = const [],
    this.actionItems = const [],
    this.updatedAt,
    this.raw = const {},
  });

  factory PlannerNoteModel.fromJson(Map<String, dynamic> json) {
    final rawPeople = json['people'];
    final rawItems = json['action_items'];
    return PlannerNoteModel(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      template: (json['template'] ?? 'general').toString(),
      body: (json['body'] ?? '').toString(),
      isPinned: json['is_pinned'] == true,
      people: rawPeople is List
          ? rawPeople
                .whereType<Map<String, dynamic>>()
                .map(PlannerPersonModel.fromJson)
                .toList()
          : const [],
      actionItems: rawItems is List
          ? rawItems.whereType<Map<String, dynamic>>().toList()
          : const [],
      updatedAt: DateTime.tryParse('${json['updated_at']}')?.toLocal(),
      raw: json,
    );
  }

  PlannerNoteEntity toEntity() => PlannerNoteEntity(
    id: id,
    title: title,
    template: template == 'meeting'
        ? PlannerNoteTemplate.meeting
        : PlannerNoteTemplate.general,
    body: body,
    isPinned: isPinned,
    people: people.map((p) => p.toEntity()).toList(),
    actionItems: actionItems.map(_item).toList(),
    updatedAt: updatedAt,
    extras: _extras(),
  );

  PlannerNoteExtras _extras() => PlannerNoteExtras(
    tags: [
      for (final t in (raw['tags'] as List? ?? const []))
        if ('$t'.trim().isNotEmpty) '$t'.trim(),
    ],
    attachments: [
      for (final a in PlannerJson.maps(raw['attachments']))
        PlannerAttachment(
          url: PlannerJson.str(a['url']),
          name: PlannerJson.str(a['name']),
        ),
    ],
    voiceClips: [
      for (final v in PlannerJson.maps(raw['voice_clips']))
        PlannerVoiceClip(
          url: PlannerJson.str(v['url']),
          seconds: PlannerJson.integer(v['duration_seconds']),
          transcript: PlannerJson.strOrNull(v['transcript']),
        ),
    ],
    remindAt: PlannerJson.instant(raw['remind_at']),
  );

  static PlannerActionItemEntity _item(Map<String, dynamic> json) {
    final task = json['task_id'];
    return PlannerActionItemEntity(
      id: (json['id'] ?? '').toString(),
      text: (json['text'] ?? '').toString(),
      isDone: json['is_done'] == true,
      taskId: task == null ? null : task.toString(),
    );
  }
}
