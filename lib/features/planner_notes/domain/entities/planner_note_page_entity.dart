import 'package:equatable/equatable.dart';
import 'planner_note_entity.dart';

enum PlannerNoteFilter { all, pinned }

class PlannerNotePageEntity extends Equatable {
  final List<PlannerNoteEntity> items;
  final int page;
  final bool hasMore;

  const PlannerNotePageEntity({
    this.items = const [],
    this.page = 1,
    this.hasMore = false,
  });

  @override
  List<Object?> get props => [items, page, hasMore];
}
