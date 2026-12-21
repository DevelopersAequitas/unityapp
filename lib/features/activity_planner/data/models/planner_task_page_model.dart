import '../../domain/entities/planner_task_page_entity.dart';
import 'planner_task_model.dart';

class PlannerTaskPageModel {
  final List<PlannerTaskModel> items;
  final int page;
  final int totalPages;

  const PlannerTaskPageModel({
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
  });

  factory PlannerTaskPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final pagination = json['pagination'];
    final meta = pagination is Map<String, dynamic> ? pagination : const {};
    return PlannerTaskPageModel(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(PlannerTaskModel.fromJson)
                .toList()
          : const [],
      page: int.tryParse('${meta['page']}') ?? 1,
      totalPages: int.tryParse('${meta['total_pages']}') ?? 1,
    );
  }

  PlannerTaskPageEntity toEntity() => PlannerTaskPageEntity(
    items: items.map((t) => t.toEntity()).toList(),
    page: page,
    hasMore: page < totalPages,
  );
}
