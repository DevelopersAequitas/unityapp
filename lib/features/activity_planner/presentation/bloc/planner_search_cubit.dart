import 'dart:async';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../planner_goals/domain/entities/planner_goal_entity.dart';
import '../../../planner_goals/domain/entities/planner_goal_enums.dart';
import '../../../planner_goals/domain/entities/planner_goal_page_entity.dart';
import '../../../planner_goals/domain/usecases/get_planner_goals_usecase.dart';
import '../../../planner_milestones/domain/entities/planner_milestone_entity.dart';
import '../../../planner_milestones/domain/entities/planner_milestone_page_entity.dart';
import '../../../planner_milestones/domain/usecases/get_planner_milestones_usecase.dart';
import '../../../planner_notes/domain/entities/planner_note_entity.dart';
import '../../../planner_notes/domain/entities/planner_note_page_entity.dart';
import '../../../planner_notes/domain/usecases/get_planner_notes_usecase.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';
import '../../domain/usecases/get_planner_tasks_usecase.dart';

class PlannerSearchState extends Equatable {
  final String query;
  final bool isSearching;
  final List<PlannerTaskEntity> tasks;
  final List<PlannerNoteEntity> notes;
  final List<PlannerGoalEntity> goals;
  final List<PlannerMilestoneEntity> milestones;

  const PlannerSearchState({
    this.query = '',
    this.isSearching = false,
    this.tasks = const [],
    this.notes = const [],
    this.goals = const [],
    this.milestones = const [],
  });

  bool get hasResults =>
      tasks.isNotEmpty ||
      notes.isNotEmpty ||
      goals.isNotEmpty ||
      milestones.isNotEmpty;

  @override
  List<Object?> get props => [
    query,
    isSearching,
    tasks,
    notes,
    goals,
    milestones,
  ];
}

/// One search over tasks, notes, goals and milestones. Notes are searched by
/// the server; the others are matched here on what the server returns.
class PlannerSearchCubit extends Cubit<PlannerSearchState> {
  final GetPlannerTasksUseCase _tasks;
  final GetPlannerNotesUseCase _notes;
  final GetPlannerGoalsUseCase _goals;
  final GetPlannerMilestonesUseCase _milestones;
  Timer? _debounce;

  PlannerSearchCubit({
    required GetPlannerTasksUseCase getTasks,
    required GetPlannerNotesUseCase getNotes,
    required GetPlannerGoalsUseCase getGoals,
    required GetPlannerMilestonesUseCase getMilestones,
  }) : _tasks = getTasks,
       _notes = getNotes,
       _goals = getGoals,
       _milestones = getMilestones,
       super(const PlannerSearchState());

  static bool _hit(String text, String q) =>
      text.toLowerCase().contains(q.toLowerCase());

  void queryChanged(String text) {
    _debounce?.cancel();
    final q = text.trim();
    if (q.length < 2) {
      emit(PlannerSearchState(query: q));
      return;
    }
    emit(PlannerSearchState(query: q, isSearching: true));
    _debounce = Timer(const Duration(milliseconds: 300), () => _run(q));
  }

  Future<T> _safe<T>(Future<T> Function() call, T empty) async {
    try {
      return await call();
    } catch (_) {
      return empty;
    }
  }

  Future<void> _run(String q) async {
    final (tasks, notes, goals, milestones) = await (
      _safe(
        () => _tasks(filter: PlannerTaskFilter.all),
        const PlannerTaskPageEntity(items: []),
      ),
      _safe(
        () => _notes(filter: PlannerNoteFilter.all, query: q),
        const PlannerNotePageEntity(items: []),
      ),
      _safe(
        () => _goals(filter: PlannerGoalFilter.all),
        const PlannerGoalPageEntity(items: []),
      ),
      _safe(
        () => _milestones(view: PlannerMilestoneView.keyDates),
        const PlannerMilestonePageEntity(items: []),
      ),
    ).wait;
    // A newer search has started since this one did.
    if (isClosed || state.query != q) return;
    emit(
      PlannerSearchState(
        query: q,
        tasks: [
          for (final t in tasks.items)
            if (_hit(t.title, q)) t,
        ],
        notes: notes.items,
        goals: [
          for (final g in goals.items)
            if (_hit(g.name, q)) g,
        ],
        milestones: [
          for (final m in milestones.items)
            if (_hit(m.title, q)) m,
        ],
      ),
    );
  }

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }
}
