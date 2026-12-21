import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_note_page_entity.dart';

sealed class PlannerNotesEvent extends Equatable {
  const PlannerNotesEvent();

  @override
  List<Object?> get props => [];
}

class PlannerNotesRequested extends PlannerNotesEvent {
  /// Null keeps the filter or search the bloc already has.
  final PlannerNoteFilter? filter;
  final String? query;
  final bool refresh;

  const PlannerNotesRequested({this.filter, this.query, this.refresh = false});

  @override
  List<Object?> get props => [filter, query, refresh];
}

class PlannerNotesLoadMoreRequested extends PlannerNotesEvent {
  const PlannerNotesLoadMoreRequested();
}
