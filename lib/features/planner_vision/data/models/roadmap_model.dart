import '../../../activity_planner/data/models/planner_json.dart';
import '../../domain/entities/roadmap_entities.dart';
import '../../domain/entities/vision_entities.dart';
import 'vision_models.dart';

class RoadmapModel {
  const RoadmapModel(this.json);
  final Map<String, dynamic> json;

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map<String, dynamic> ? value : const {};

  static List<String> _texts(dynamic value) => [
    if (value is List)
      for (final text in value)
        if (PlannerJson.str(text).isNotEmpty) PlannerJson.str(text),
  ];

  static List<VisionEntryEntity> _entries(dynamic v, VisionEntryKind kind) => [
    for (final entry in PlannerJson.maps(v))
      VisionEntryModel(entry).toEntity(kind),
  ];

  RoadmapEntity toEntity() {
    final content = _map(json['content']);
    final answers = _map(json['answers']);
    final review = _map(json['review']);
    return RoadmapEntity(
      pages: {
        for (final page in _map(content['pages']).entries)
          page.key: RoadmapPageEntity(
            question: PlannerJson.str(_map(page.value)['question']),
            hint: PlannerJson.str(_map(page.value)['hint']),
            ideas: _texts(_map(page.value)['ideas']),
          ),
      },
      rules: _texts(content['rules']),
      profile: VisionEntryModel(
        _map(answers['profile']),
      ).toEntity(VisionEntryKind.profile).fields,
      entries: {
        VisionEntryKind.timeline: _entries(
          answers['timeline'],
          VisionEntryKind.timeline,
        ),
        VisionEntryKind.lesson: _entries(
          answers['proud'],
          VisionEntryKind.lesson,
        ),
        VisionEntryKind.regret: _entries(
          answers['regrets'],
          VisionEntryKind.regret,
        ),
        VisionEntryKind.idea: _entries(answers['ideas'], VisionEntryKind.idea),
      },
      priorities: [
        for (final priority in PlannerJson.maps(answers['priorities']))
          VisionPriorityModel(priority).toEntity(),
      ],
      statuses: {
        for (final step in PlannerJson.maps(json['steps']))
          if (RoadmapStep.byKey(step['key']) case final key?)
            key:
                RoadmapStepStatus.values.asNameMap()[step['status']] ??
                RoadmapStepStatus.todo,
      },
      nextStep: RoadmapStep.byKey(json['next_step']),
      isFinished: PlannerJson.strOrNull(json['finished_at']) != null,
      review:
          RoadmapReview.values.asNameMap()[review['frequency']] ??
          RoadmapReview.monthly,
      isReviewDue: review['is_due'] == true,
    );
  }

  static Map<String, dynamic> change(RoadmapChange change) => {
    'skip_step': ?change.skipStep?.key,
    'review_frequency': ?change.review?.name,
    if (change.isFinishing) 'finish': true,
    if (change.isReviewed) 'reviewed': true,
  };
}
