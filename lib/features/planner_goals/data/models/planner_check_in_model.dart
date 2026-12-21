import '../../../activity_planner/data/models/planner_json.dart';
import '../../domain/entities/planner_check_in_entity.dart';

class PlannerCheckInModel {
  final Map<String, dynamic> json;

  const PlannerCheckInModel(this.json);

  PlannerCheckInEntity toEntity() {
    final goal = json['goal'];
    return PlannerCheckInEntity(
      id: PlannerJson.str(json['id']),
      goalId: goal is Map
          ? PlannerJson.str(goal['id'])
          : PlannerJson.str(json['goal_id']),
      goalName: goal is Map ? PlannerJson.strOrNull(goal['name']) : null,
      date: PlannerJson.date(json['date']) ?? DateTime.now(),
      value: PlannerJson.number(json['value']),
      reference: PlannerJson.strOrNull(json['reference']),
      note: PlannerJson.strOrNull(json['note']),
      isAutomatic: json['source'] == 'automatic',
    );
  }
}

class PlannerCheckInResultModel {
  final PlannerCheckInModel checkIn;
  final Map<String, dynamic>? match;

  const PlannerCheckInResultModel({required this.checkIn, this.match});

  factory PlannerCheckInResultModel.fromJson(Map<String, dynamic> json) {
    final match = json['possible_match'];
    final inner = json['check_in'];
    return PlannerCheckInResultModel(
      checkIn: PlannerCheckInModel(
        inner is Map<String, dynamic> ? inner : json,
      ),
      match: match is Map<String, dynamic> ? match : null,
    );
  }

  PlannerCheckInResult toEntity() => PlannerCheckInResult(
    checkIn: checkIn.toEntity(),
    possibleMatch: match == null
        ? null
        : PlannerPossibleMatch(
            dealId: PlannerJson.str(match!['deal_id']),
            label: PlannerJson.str(match!['label']),
          ),
  );
}

class PlannerCheckInPageModel {
  final List<PlannerCheckInModel> items;
  final int page;
  final int totalPages;

  const PlannerCheckInPageModel({
    required this.items,
    required this.page,
    required this.totalPages,
  });

  factory PlannerCheckInPageModel.fromJson(Map<String, dynamic> json) {
    final pg = json['pagination'];
    return PlannerCheckInPageModel(
      items: PlannerJson.maps(
        json['items'],
      ).map(PlannerCheckInModel.new).toList(),
      page: pg is Map ? PlannerJson.integer(pg['page']) : 1,
      totalPages: pg is Map ? PlannerJson.integer(pg['total_pages']) : 1,
    );
  }

  PlannerCheckInPageEntity toEntity() => PlannerCheckInPageEntity(
    items: items.map((c) => c.toEntity()).toList(),
    page: page,
    hasMore: page < totalPages,
  );
}
