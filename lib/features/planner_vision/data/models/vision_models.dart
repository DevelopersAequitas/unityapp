import '../../../activity_planner/data/models/planner_json.dart';
import '../../domain/entities/vision_entities.dart';

class VisionEntryModel {
  final Map<String, dynamic> json;

  const VisionEntryModel(this.json);

  bool get hasId => PlannerJson.str(json['id']).isNotEmpty;

  VisionEntryEntity toEntity(VisionEntryKind kind) => VisionEntryEntity(
    id: PlannerJson.str(json['id']),
    kind: kind,
    fields: _strings(json),
  );

  /// Every answer except the id, as text.
  static Map<String, String> _strings(Map<String, dynamic> map) => {
    for (final e in map.entries)
      if (e.key != 'id' &&
          e.value != null &&
          e.value is! Map &&
          e.value is! List)
        e.key: e.value.toString(),
  };
}

class VisionPriorityModel {
  static const sectionKeys = ['smart', 'purpose', 'obstacles', 'next_action'];

  final Map<String, dynamic> json;

  const VisionPriorityModel(this.json);

  VisionPriorityEntity toEntity() {
    final idea = json['idea'];
    return VisionPriorityEntity(
      id: PlannerJson.str(json['id']),
      slot: PlannerJson.integer(json['slot']),
      ideaId: idea is Map ? PlannerJson.str(idea['id']) : '',
      ideaTitle: idea is Map ? PlannerJson.str(idea['title']) : '',
      firstStep: PlannerJson.str(json['first_step']),
      sections: {
        for (final key in sectionKeys)
          if (json[key] is Map<String, dynamic>)
            key: VisionEntryModel._strings(json[key] as Map<String, dynamic>),
      },
      goalId: PlannerJson.strOrNull(json['goal_id']),
      taskId: PlannerJson.strOrNull(json['task_id']),
    );
  }
}

class VisionBoardModel {
  final List<VisionEntryModel> ideas;
  final List<VisionPriorityModel> priorities;

  const VisionBoardModel({required this.ideas, required this.priorities});

  factory VisionBoardModel.fromJson(Map<String, dynamic> json) =>
      VisionBoardModel(
        ideas: PlannerJson.maps(
          json['ideas'],
        ).map(VisionEntryModel.new).toList(),
        priorities: PlannerJson.maps(
          json['priorities'],
        ).map(VisionPriorityModel.new).toList(),
      );

  VisionBoardEntity toEntity() => VisionBoardEntity(
    ideas: ideas.map((i) => i.toEntity(VisionEntryKind.idea)).toList(),
    priorities: priorities.map((p) => p.toEntity()).toList(),
  );
}

class VisionOverviewModel {
  final Map<String, dynamic> json;

  const VisionOverviewModel(this.json);

  VisionOverviewEntity toEntity() => VisionOverviewEntity(
    hasProfile: json['has_profile'] == true,
    timelineCount: PlannerJson.integer(json['timeline_count']),
    lessonCount: PlannerJson.integer(json['lesson_count']),
    ideaCount: PlannerJson.integer(json['idea_count']),
    priorityCount: PlannerJson.integer(json['priority_count']),
  );
}
