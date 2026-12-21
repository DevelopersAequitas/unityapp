import '../../domain/entities/planner_note_page_entity.dart';
import 'planner_note_model.dart';

class PlannerNotePageModel {
  final List<PlannerNoteModel> items;
  final int page;
  final int totalPages;

  const PlannerNotePageModel({
    this.items = const [],
    this.page = 1,
    this.totalPages = 1,
  });

  factory PlannerNotePageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final pagination = json['pagination'];
    final meta = pagination is Map<String, dynamic> ? pagination : const {};
    return PlannerNotePageModel(
      items: rawItems is List
          ? rawItems
                .whereType<Map<String, dynamic>>()
                .map(PlannerNoteModel.fromJson)
                .toList()
          : const [],
      page: int.tryParse('${meta['page']}') ?? 1,
      totalPages: int.tryParse('${meta['total_pages']}') ?? 1,
    );
  }

  PlannerNotePageEntity toEntity() => PlannerNotePageEntity(
    items: items.map((n) => n.toEntity()).toList(),
    page: page,
    hasMore: page < totalPages,
  );
}
