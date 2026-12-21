import '../../../activity_planner/data/models/planner_json.dart';
import '../../../activity_planner/domain/entities/planner_link_option.dart';
import '../../domain/entities/planner_goal_entity.dart';
import '../../domain/entities/planner_goal_page_entity.dart';
import 'planner_goal_keys.dart';

class PlannerGoalModel {
  final Map<String, dynamic> json;

  const PlannerGoalModel(this.json);

  PlannerGoalEntity toEntity() {
    final now = DateTime.now();
    final start = PlannerJson.date(json['period_start']) ?? now;
    final parent = json['parent_goal'];
    final checkIn = json['check_in'];
    return PlannerGoalEntity(
      id: PlannerJson.str(json['id']),
      name: PlannerJson.str(json['name']),
      category: PlannerGoalKeys.categoryOf(json['category']),
      measureKey: PlannerJson.str(json['measure']),
      targetType: PlannerGoalKeys.typeOf(json['target_type']),
      baseline: PlannerJson.number(json['baseline_value']),
      target: PlannerJson.number(json['target_value']),
      current: PlannerJson.number(json['current_value']),
      periodStart: start,
      periodEnd: PlannerJson.date(json['period_end']) ?? start,
      tracking: PlannerGoalKeys.trackingOf(json['tracking_mode']),
      source: PlannerGoalKeys.sourceOf(json['source']),
      status: PlannerGoalKeys.statusOf(json['status']),
      checkInWeekday: checkIn is Map ? _int(checkIn['weekday']) : null,
      checkInMinutes: checkIn is Map
          ? _int(checkIn['minutes_after_midnight'])
          : null,
      parentGoalId: parent is Map ? PlannerJson.strOrNull(parent['id']) : null,
      parentGoalName: parent is Map
          ? PlannerJson.strOrNull(parent['name'])
          : null,
      lastUpdate: PlannerJson.strOrNull(json['last_update']),
      nextAction: PlannerJson.strOrNull(json['next_action']),
      achievedOn: PlannerJson.date(json['achieved_on']),
      linkedTasks: _links(json['linked_tasks']),
      linkedNotes: _links(json['linked_notes']),
      linkedMilestones: _links(json['linked_milestones']),
      history: [
        for (final h in PlannerJson.maps(json['history']))
          PlannerGoalHistoryEntry(
            at: PlannerJson.instant(h['at']) ?? now,
            previousTarget: PlannerJson.number(h['previous_target']),
            previousEnd: PlannerJson.date(h['previous_period_end']) ?? start,
            reason: PlannerJson.str(h['reason']),
          ),
      ],
    );
  }

  static int? _int(dynamic v) => v == null ? null : PlannerJson.integer(v);

  static List<PlannerLinkOption> _links(dynamic raw) => [
    for (final m in PlannerJson.maps(raw))
      PlannerLinkOption(
        id: PlannerJson.str(m['id']),
        label: PlannerJson.str(m['title'] ?? m['name']),
      ),
  ];
}

class PlannerGoalPageModel {
  final List<PlannerGoalModel> items;
  final int page;
  final int totalPages;

  const PlannerGoalPageModel({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  factory PlannerGoalPageModel.fromJson(Map<String, dynamic> json) {
    final pg = json['pagination'];
    return PlannerGoalPageModel(
      items: PlannerJson.maps(json['items']).map(PlannerGoalModel.new).toList(),
      page: pg is Map ? PlannerJson.integer(pg['page']) : 1,
      totalPages: pg is Map ? PlannerJson.integer(pg['total_pages']) : 1,
    );
  }

  PlannerGoalPageEntity toEntity() => PlannerGoalPageEntity(
    items: items.map((g) => g.toEntity()).toList(),
    page: page,
    hasMore: page < totalPages,
  );
}
