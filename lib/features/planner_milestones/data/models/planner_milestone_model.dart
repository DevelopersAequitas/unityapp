import '../../../activity_planner/data/models/planner_json.dart';
import '../../../activity_planner/data/models/planner_person_model.dart';
import '../../domain/entities/planner_milestone_entity.dart';
import '../../domain/entities/planner_milestone_page_entity.dart';

class PlannerMilestoneModel {
  final Map<String, dynamic> json;

  const PlannerMilestoneModel(this.json);

  PlannerMilestoneEntity toEntity() {
    final target = PlannerJson.date(json['target_date']) ?? DateTime.now();
    final goal = json['goal'];
    final person = json['person'];
    final evidence = json['evidence'];
    return PlannerMilestoneEntity(
      id: PlannerJson.str(json['id']),
      title: PlannerJson.str(json['title']),
      targetDate: target,
      originalTargetDate:
          PlannerJson.date(json['original_target_date']) ?? target,
      status: json['status'] == 'achieved'
          ? PlannerMilestoneStatus.achieved
          : PlannerMilestoneStatus.open,
      goalId: goal is Map ? PlannerJson.strOrNull(goal['id']) : null,
      goalName: goal is Map ? PlannerJson.strOrNull(goal['name']) : null,
      person: person is Map<String, dynamic>
          ? PlannerPersonModel.fromJson(person).toEntity()
          : null,
      reminderDays: [
        for (final d in (json['reminder_days_before'] as List? ?? const []))
          PlannerJson.integer(d),
      ],
      tasks: [
        for (final t in PlannerJson.maps(json['tasks']))
          PlannerMilestoneTaskEntity(
            id: PlannerJson.str(t['id']),
            title: PlannerJson.str(t['title']),
            isDone: t['is_done'] == true,
          ),
      ],
      hasAnniversary: json['has_anniversary'] == true,
      nextAnniversary: PlannerJson.date(json['next_anniversary']),
      achievedOn: PlannerJson.date(json['achieved_on']),
      evidenceUrl: evidence is Map
          ? PlannerJson.strOrNull(evidence['url'])
          : null,
      evidenceName: evidence is Map
          ? PlannerJson.strOrNull(evidence['name'])
          : null,
    );
  }
}

class PlannerMilestonePageModel {
  final List<PlannerMilestoneModel> items;
  final int page;
  final int totalPages;

  const PlannerMilestonePageModel({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  factory PlannerMilestonePageModel.fromJson(Map<String, dynamic> json) {
    final pagination = json['pagination'];
    return PlannerMilestonePageModel(
      items: PlannerJson.maps(
        json['items'],
      ).map(PlannerMilestoneModel.new).toList(),
      page: pagination is Map ? PlannerJson.integer(pagination['page']) : 1,
      totalPages: pagination is Map
          ? PlannerJson.integer(pagination['total_pages'])
          : 1,
    );
  }

  PlannerMilestonePageEntity toEntity() => PlannerMilestonePageEntity(
    items: items.map((m) => m.toEntity()).toList(),
    page: page,
    hasMore: page < totalPages,
  );
}
