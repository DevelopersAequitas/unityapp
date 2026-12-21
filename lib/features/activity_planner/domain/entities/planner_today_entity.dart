import 'package:equatable/equatable.dart';
import 'planner_task_entity.dart';

/// Everything the member needs for one day: unresolved overdue work first,
/// then all-day items, then timed items in due order.
class PlannerTodayEntity extends Equatable {
  final DateTime date;
  final List<PlannerTaskEntity> overdue;
  final List<PlannerTaskEntity> allDay;
  final List<PlannerTaskEntity> timed;

  /// Open tasks due in the next 7 days, and follow-ups. Null when the server
  /// does not send them yet, and the app then works them out itself.
  final List<PlannerTaskEntity>? upcoming;
  final List<PlannerTaskEntity>? followUps;

  const PlannerTodayEntity({
    required this.date,
    this.overdue = const [],
    this.allDay = const [],
    this.timed = const [],
    this.upcoming,
    this.followUps,
  });

  bool get isEmpty => overdue.isEmpty && allDay.isEmpty && timed.isEmpty;

  /// True when the server sent both lists.
  bool get hasAgenda => upcoming != null && followUps != null;

  @override
  List<Object?> get props => [
    date,
    overdue,
    allDay,
    timed,
    upcoming,
    followUps,
  ];
}
