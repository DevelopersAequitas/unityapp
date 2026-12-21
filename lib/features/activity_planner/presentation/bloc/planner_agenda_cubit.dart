import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/planner_task_entity.dart';
import '../../domain/entities/planner_task_page_entity.dart';
import '../../domain/usecases/get_planner_tasks_usecase.dart';

class PlannerAgendaState extends Equatable {
  final bool isLoaded;

  /// Open tasks due after today and up to a week from now, soonest first.
  final List<PlannerTaskEntity> dueThisWeek;

  /// Open tasks that involve a person, or are named as a follow-up.
  final List<PlannerTaskEntity> followUps;

  const PlannerAgendaState({
    this.isLoaded = false,
    this.dueThisWeek = const [],
    this.followUps = const [],
  });

  @override
  List<Object?> get props => [isLoaded, dueThisWeek, followUps];
}

/// What Today adds to the tasks due now: this week's tasks and follow-ups.
class PlannerAgendaCubit extends Cubit<PlannerAgendaState> {
  final GetPlannerTasksUseCase _getTasks;

  PlannerAgendaCubit({required GetPlannerTasksUseCase getTasks})
    : _getTasks = getTasks,
      super(const PlannerAgendaState());

  Future<void>? _loading;
  bool _serverCovers = false;

  /// True when the server already sends the week and the follow-ups with
  /// Today, so the phone has nothing to load or work out.
  void serverCovers(bool value) => _serverCovers = value;

  /// Loads again unless a load is already running, so several screens asking
  /// at once cost one request.
  Future<void> load() {
    if (_serverCovers) return Future.value();
    return _loading ??= _load().whenComplete(() => _loading = null);
  }

  Future<void> _load() async {
    final open = <PlannerTaskEntity>[];
    try {
      for (var page = 1; page <= 3; page++) {
        final result = await _getTasks(
          filter: PlannerTaskFilter.open,
          page: page,
        );
        open.addAll(result.items);
        if (!result.hasMore) break;
      }
    } catch (_) {
      // Show what was loaded; Today itself still works.
    }
    if (isClosed) return;
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final weekEnd = DateTime(now.year, now.month, now.day + 8);
    final week = [
      for (final t in open)
        if (t.dueAt != null &&
            !t.dueAt!.isBefore(tomorrow) &&
            t.dueAt!.isBefore(weekEnd))
          t,
    ]..sort((a, b) => a.dueAt!.compareTo(b.dueAt!));
    final follow =
        [
          for (final t in open)
            if (t.isFollowUp ??
                (t.people.isNotEmpty ||
                    t.title.toLowerCase().contains('follow')))
              t,
        ]..sort(
          (a, b) =>
              (a.dueAt ?? DateTime(9999)).compareTo(b.dueAt ?? DateTime(9999)),
        );
    emit(
      PlannerAgendaState(
        isLoaded: true,
        dueThisWeek: week.take(8).toList(),
        followUps: follow.take(8).toList(),
      ),
    );
  }
}
