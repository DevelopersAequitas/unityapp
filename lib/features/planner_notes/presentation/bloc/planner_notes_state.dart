import 'package:equatable/equatable.dart';
import '../../domain/entities/planner_note_entity.dart';
import '../../domain/entities/planner_note_page_entity.dart';

enum PlannerNotesStatus { initial, loading, success, failure }

class PlannerNotesState extends Equatable {
  final PlannerNotesStatus status;
  final PlannerNoteFilter filter;
  final String query;
  final List<PlannerNoteEntity> notes;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final String? errorMessage;

  /// True while a pull-to-refresh is in flight. Every emission resets it.
  final bool isRefreshing;

  /// One-shot message for a failed action. Every emission resets it.
  final String? actionError;

  const PlannerNotesState({
    this.status = PlannerNotesStatus.initial,
    this.filter = PlannerNoteFilter.all,
    this.query = '',
    this.notes = const [],
    this.page = 1,
    this.hasMore = false,
    this.isLoadingMore = false,
    this.errorMessage,
    this.isRefreshing = false,
    this.actionError,
  });

  PlannerNotesState copyWith({
    PlannerNotesStatus? status,
    PlannerNoteFilter? filter,
    String? query,
    List<PlannerNoteEntity>? notes,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    String? errorMessage,
    bool? isRefreshing,
    String? actionError,
  }) {
    return PlannerNotesState(
      status: status ?? this.status,
      filter: filter ?? this.filter,
      query: query ?? this.query,
      notes: notes ?? this.notes,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage,
      isRefreshing: isRefreshing ?? false,
      actionError: actionError,
    );
  }

  @override
  List<Object?> get props => [
    status,
    filter,
    query,
    notes,
    page,
    hasMore,
    isLoadingMore,
    errorMessage,
    isRefreshing,
    actionError,
  ];
}
